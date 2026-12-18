#define _GNU_SOURCE
#include <stdio.h>
#include <string.h>
#include <unistd.h>
#include <dlfcn.h>
#include <sys/syscall.h>
#undef fwrite_unlocked
#undef fread_unlocked

static void rawlog(const char *s, size_t n) { syscall(SYS_write, 2, s, n); }

__attribute__((constructor)) static void onload(void)
{
    const char m[] = "HOOK loaded\n";
    rawlog(m, sizeof m - 1);
}

static void log_io(const char *tag, size_t len, const void *p)
{
    char m[256];
    int k = snprintf(m, sizeof m, "HOOK %s bytes=%zu data=%.*s\n", tag, len,
                     (int)(len < 16 ? len : 16), (const char *)p);
    rawlog(m, (size_t)k);
}

/* coreutils 用 __fread_unlocked_chk / fwrite_unlocked，逐个接管 */
size_t __fread_unlocked_chk(void *p, size_t s, size_t n, size_t bl, FILE *f)
{
    static size_t (*real)(void *, size_t, size_t, size_t, FILE *);
    if (!real) real = (size_t (*)(void *, size_t, size_t, size_t, FILE *))dlsym(RTLD_NEXT, "__fread_unlocked_chk");
    size_t r = real(p, s, n, bl, f);
    if (f == stdin && r > 0) log_io("fread_unlocked stdin", r * s, p);
    return r;
}

size_t fread_unlocked(void *p, size_t s, size_t n, FILE *f)
{
    static size_t (*real)(void *, size_t, size_t, FILE *);
    if (!real) real = (size_t (*)(void *, size_t, size_t, FILE *))dlsym(RTLD_NEXT, "fread_unlocked");
    size_t r = real(p, s, n, f);
    if (f == stdin && r > 0) log_io("fread_unlocked stdin", r * s, p);
    return r;
}

size_t fwrite_unlocked(const void *p, size_t s, size_t n, FILE *f)
{
    static size_t (*real)(const void *, size_t, size_t, FILE *);
    if (!real) real = (size_t (*)(const void *, size_t, size_t, FILE *))dlsym(RTLD_NEXT, "fwrite_unlocked");
    if (f == stdout && n > 0) log_io("fwrite_unlocked stdout", s * n, p);
    return real(p, s, n, f);
}

size_t fwrite(const void *p, size_t s, size_t n, FILE *f)
{
    static size_t (*real)(const void *, size_t, size_t, FILE *);
    if (!real) real = (size_t (*)(const void *, size_t, size_t, FILE *))dlsym(RTLD_NEXT, "fwrite");
    if (f == stdout && n > 0) log_io("fwrite stdout", s * n, p);
    return real(p, s, n, f);
}

ssize_t read(int fd, void *buf, size_t n)
{
    static ssize_t (*real)(int, void *, size_t);
    if (!real) real = (ssize_t (*)(int, void *, size_t))dlsym(RTLD_NEXT, "read");
    ssize_t r = real(fd, buf, n);
    if (fd == 0 && r > 0) log_io("read stdin", (size_t)r, buf);
    return r;
}

ssize_t write(int fd, const void *buf, size_t n)
{
    static ssize_t (*real)(int, const void *, size_t);
    if (!real) real = (ssize_t (*)(int, const void *, size_t))dlsym(RTLD_NEXT, "write");
    if (fd == 1 && n > 0) log_io("write stdout", n, buf);
    return real(fd, buf, n);
}
