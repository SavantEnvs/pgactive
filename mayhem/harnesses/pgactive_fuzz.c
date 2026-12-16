/*
 * pgactive_fuzz: runs one PostgreSQL single-user session per input, with pgactive preloaded.
 *
 *   pgactive_fuzz <mode> <input-file>
 *
 * The binary is PostgreSQL itself: postgres's main() (renamed pg_real_main by build.sh) linked
 * with every backend object. For each input it copies the template data directory made by
 * build.sh (CREATE EXTENSION pgactive done, tables fuzz_t/fuzz_u) to a fresh directory under
 * $TMPDIR, builds a SQL script from the input according to <mode>, and runs
 * `postgres --single -j` on it in a child process. A child killed by a signal (ASan/UBSan report
 * with abort_on_error, a failed Assert(), SIGSEGV) is re-raised here so the fuzzer sees the crash.
 * The fresh copy means each input's result depends only on that input.
 *
 * A single-user session always runs as the bootstrap superuser, which could write outside the
 * scratch directory (COPY ... TO '/path' or TO PROGRAM, lo_export, CREATE TABLESPACE, C-language
 * functions) and so change the template or the install that later inputs read. In the modes that
 * run input as SQL (sql, ddl) the session therefore becomes the plain role FUZZ_ROLE before the
 * input's first statement: a post_parse_analyze_hook, run once on the harness's leading
 * `SELECT 1`, calls PostgreSQL's InitializeSessionUserId() for it, so the authenticated user,
 * the session user and session_authorization's reset value all become FUZZ_ROLE and SET/RESET
 * SESSION AUTHORIZATION cannot go back. template.sql gives that role the tables, the database
 * and pgactive's functions and tables; it holds no superuser-only rights (no file or program
 * access).
 *
 * Modes (each is one Mayhem target):
 *   sql       the input is a SQL script (statements end with ";" + blank line, `-j` mode)
 *   seclabel  the input is the JSON text of SECURITY LABEL FOR pgactive ON TABLE / ON DATABASE,
 *             then read back by pgactive_get_table_replication_sets()
 *   slotname  the input is a slot / replication-identifier name parsed by
 *             pgactive_parse_slot_name() and pgactive_parse_replident_name()
 *   ddl       the input is the command given to pgactive_replicate_ddl_command()
 *   conninfo  the input is two connection strings (split at the first newline, or halved)
 *             given to pgactive_conninfo_cmp()
 *
 * pgactive.so is linked as a DT_NEEDED library, so it is mapped (and its AFL edges registered)
 * before the fork server starts; postgres's own shared_preload_libraries load then finds it
 * already mapped and calls its _PG_init() as usual.
 */
#define _GNU_SOURCE
#include <dirent.h>
#include <errno.h>
#include <fcntl.h>
#include <limits.h>
#include <signal.h>
#include <stdbool.h>
#include <stdio.h>
#include <stdlib.h>
#include <string.h>
#include <sys/prctl.h>
#include <sys/stat.h>
#include <sys/types.h>
#include <sys/wait.h>
#include <unistd.h>

extern int pg_real_main(int argc, char *argv[]);

/* From PostgreSQL 17 (parser/analyze.h, miscadmin.h); Oid is unsigned int. */
typedef void (*pg_post_parse_analyze_hook_type) (void *pstate, void *query, void *jstate);
extern pg_post_parse_analyze_hook_type post_parse_analyze_hook;
extern void InitializeSessionUserId(const char *rolename, unsigned int roleid, bool bypass_login_check);

#define FUZZ_ROLE "fuzz_user"

static pg_post_parse_analyze_hook_type prev_post_parse_analyze_hook;
static bool privileges_dropped;

static void drop_superuser(void *pstate, void *query, void *jstate)
{
	if (!privileges_dropped) {
		privileges_dropped = true;
		InitializeSessionUserId(FUZZ_ROLE, 0, false);
	}
	if (prev_post_parse_analyze_hook)
		prev_post_parse_analyze_hook(pstate, query, jstate);
}

static void die(const char *what)
{
	perror(what);
	exit(2);
}

static void *read_file(const char *path, size_t *len)
{
	FILE *f = fopen(path, "rb");
	char *buf = NULL;
	size_t cap = 0, n = 0, r;

	if (!f)
		die(path);
	do {
		if (n == cap) {
			cap = cap ? cap * 2 : 4096;
			buf = realloc(buf, cap + 1);
			if (!buf)
				die("realloc");
		}
		r = fread(buf + n, 1, cap - n, f);
		n += r;
	} while (r > 0);
	fclose(f);
	buf[n] = '\0';
	*len = n;
	return buf;
}

static void copy_tree(const char *src, const char *dst)
{
	DIR *d = opendir(src);
	struct dirent *e;
	char s[PATH_MAX], t[PATH_MAX], buf[65536];

	if (!d)
		die(src);
	if (mkdir(dst, 0700) != 0 && errno != EEXIST)
		die(dst);
	while ((e = readdir(d)) != NULL) {
		struct stat st;

		if (!strcmp(e->d_name, ".") || !strcmp(e->d_name, ".."))
			continue;
		snprintf(s, sizeof s, "%s/%s", src, e->d_name);
		snprintf(t, sizeof t, "%s/%s", dst, e->d_name);
		if (lstat(s, &st) != 0)
			die(s);
		if (S_ISDIR(st.st_mode))
			copy_tree(s, t);
		else if (S_ISREG(st.st_mode)) {
			int in = open(s, O_RDONLY), out;
			ssize_t r;

			if (in < 0)
				die(s);
			out = open(t, O_WRONLY | O_CREAT | O_TRUNC, 0600);
			if (out < 0)
				die(t);
			while ((r = read(in, buf, sizeof buf)) > 0)
				if (write(out, buf, (size_t) r) != r)
					die(t);
			close(in);
			close(out);
		}
	}
	closedir(d);
}

static void remove_tree(const char *path)
{
	DIR *d = opendir(path);
	struct dirent *e;
	char p[PATH_MAX];

	if (!d) {
		unlink(path);
		return;
	}
	while ((e = readdir(d)) != NULL) {
		struct stat st;

		if (!strcmp(e->d_name, ".") || !strcmp(e->d_name, ".."))
			continue;
		snprintf(p, sizeof p, "%s/%s", path, e->d_name);
		if (lstat(p, &st) == 0 && S_ISDIR(st.st_mode))
			remove_tree(p);
		else
			unlink(p);
	}
	closedir(d);
	rmdir(path);
}

/* SQL expression yielding the input bytes as text (errors on invalid UTF-8 or NUL, like any client). */
static void put_text(FILE *f, const unsigned char *p, size_t n)
{
	fputs("convert_from(decode('", f);
	for (size_t i = 0; i < n; i++)
		fprintf(f, "%02x", p[i]);
	fputs("', 'hex'), 'UTF8')", f);
}

/* Modes whose input runs as SQL: the session drops to FUZZ_ROLE first (see the top comment). */
static bool runs_input_as_sql(const char *mode)
{
	return !strcmp(mode, "sql") || !strcmp(mode, "ddl");
}

static void write_script(FILE *f, const char *mode, const unsigned char *in, size_t n)
{
	/* A statement that cannot fail, so the transaction that switches the role commits. */
	if (runs_input_as_sql(mode))
		fputs("SELECT 1;\n\n", f);
	if (!strcmp(mode, "sql")) {
		fwrite(in, 1, n, f);
		fputs(";\n\n", f);
	} else if (!strcmp(mode, "seclabel")) {
		fputs("DO $f$BEGIN EXECUTE format('SECURITY LABEL FOR pgactive ON TABLE fuzz_t IS %L', ", f);
		put_text(f, in, n);
		fputs("); END$f$;\n\n", f);
		fputs("SELECT pgactive.pgactive_get_table_replication_sets('fuzz_t');\n\n", f);
		fputs("DO $f$BEGIN EXECUTE format('SECURITY LABEL FOR pgactive ON DATABASE postgres IS %L', ", f);
		put_text(f, in, n);
		fputs("); END$f$;\n\n", f);
		fputs("SELECT * FROM pgactive.pgactive_get_replication_set_tables(ARRAY['default']);\n\n", f);
		fputs("INSERT INTO fuzz_t VALUES (100, 'x');\n\n", f);
		fputs("TRUNCATE fuzz_t;\n\n", f);
	} else if (!strcmp(mode, "slotname")) {
		fputs("SELECT * FROM pgactive.pgactive_parse_slot_name(", f);
		put_text(f, in, n);
		fputs("::name);\n\n", f);
		fputs("SELECT * FROM pgactive.pgactive_parse_replident_name(", f);
		put_text(f, in, n);
		fputs(");\n\n", f);
	} else if (!strcmp(mode, "ddl")) {
		fputs("SELECT pgactive.pgactive_replicate_ddl_command(", f);
		put_text(f, in, n);
		fputs(");\n\n", f);
	} else if (!strcmp(mode, "conninfo")) {
		const unsigned char *nl = memchr(in, '\n', n);
		size_t a = nl ? (size_t) (nl - in) : n / 2;
		size_t b = nl ? a + 1 : a;

		fputs("SELECT pgactive.pgactive_conninfo_cmp(", f);
		put_text(f, in, a);
		fputs(", ", f);
		put_text(f, in + b, n - b);
		fputs(");\n\n", f);
	} else {
		fprintf(stderr, "unknown mode %s\n", mode);
		exit(2);
	}
}

int main(int argc, char **argv)
{
	char self[PATH_MAX], tmp[PATH_MAX], datadir[PATH_MAX], script[PATH_MAX];
	const char *tmpdir = getenv("TMPDIR");
	unsigned char *in;
	size_t n;
	ssize_t sl;
	FILE *f;
	pid_t pid;
	int status;

	if (argc != 3) {
		fprintf(stderr, "usage: %s sql|seclabel|slotname|ddl|conninfo <input-file>\n", argv[0]);
		return 2;
	}
	sl = readlink("/proc/self/exe", self, sizeof self - 1);
	if (sl <= 0)
		die("readlink /proc/self/exe");
	self[sl] = '\0';

	in = read_file(argv[2], &n);

	snprintf(tmp, sizeof tmp, "%s/pgactive_fuzz.XXXXXX", tmpdir && *tmpdir ? tmpdir : "/tmp");
	if (!mkdtemp(tmp))
		die("mkdtemp");
	snprintf(datadir, sizeof datadir, "%s/data", tmp);
	snprintf(script, sizeof script, "%s/input.sql", tmp);
	copy_tree(TEMPLATE_DIR, datadir);
	f = fopen(script, "wb");
	if (!f)
		die(script);
	write_script(f, argv[1], in, n);
	fclose(f);
	free(in);

	pid = fork();
	if (pid < 0)
		die("fork");
	if (pid == 0) {
		/*
		 * ddl: pgactive_replicate_ddl_command() refuses to run while DDL replication is skipped
		 * (the default), and that setting can only be turned off globally.
		 */
		char *ddlrep = strcmp(argv[1], "ddl") ? "pgactive.skip_ddl_replication=on"
			: "pgactive.skip_ddl_replication=off";
		char *pargv[] = {self, "--single", "-j", "-D", datadir, "-c", "exit_on_error=off",
						 "-c", "log_min_messages=fatal", "-c", ddlrep, "postgres", NULL};
		int fd = open(script, O_RDONLY), nul = open("/dev/null", O_WRONLY);

		prctl(PR_SET_PDEATHSIG, SIGKILL);
		if (fd < 0 || nul < 0)
			die("open");
		dup2(fd, 0);
		dup2(nul, 1);
		close(fd);
		close(nul);
		/* the AFL fork-server pipes belong to the parent */
		close(198);
		close(199);
		if (runs_input_as_sql(argv[1])) {
			prev_post_parse_analyze_hook = post_parse_analyze_hook;
			post_parse_analyze_hook = drop_superuser;
		}
		_exit(pg_real_main(12, pargv));
	}
	while (waitpid(pid, &status, 0) < 0)
		if (errno != EINTR)
			die("waitpid");
	remove_tree(tmp);
	if (WIFSIGNALED(status)) {
		signal(WTERMSIG(status), SIG_DFL);
		raise(WTERMSIG(status));
	}
	return WIFEXITED(status) ? WEXITSTATUS(status) : 1;
}
