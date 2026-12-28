/* cdfiles - copy every file out of a CD image, on Linux or Windows.
 *
 *   cdfiles <image> <outdir>
 *
 * <image> is an .iso, a raw .img/.bin (2352-byte sectors), or a .zip holding
 * one of them. The first track must be the data track. MIT licence, see LICENSE.
 */
#define _FILE_OFFSET_BITS 64
#include <stdint.h>
#include <stdio.h>
#include <stdlib.h>
#include <string.h>
#include <ctype.h>
#include <sys/stat.h>
#include "third_party/miniz.h"
#ifdef _WIN32
#include <direct.h>
#include <windows.h>
#define fseek64 _fseeki64
#define ftell64 _ftelli64
#else
#include <unistd.h>
#define fseek64 fseeko
#define ftell64 ftello
#endif

typedef uint8_t u8; typedef uint16_t u16; typedef uint32_t u32; typedef uint64_t u64;
static u16 r16(const u8 *p){ return p[0] | p[1] << 8; }
static u32 r32(const u8 *p){ return r16(p) | (u32)r16(p + 2) << 16; }

static char tmpfile_path[4096];
static void die(const char *m, const char *a)
{
    fprintf(stderr, "cdfiles: %s%s%s\n", m, a ? ": " : "", a ? a : "");
    if (*tmpfile_path) remove(tmpfile_path);
    exit(1);
}
static void *xmalloc(size_t n){ void *p = malloc(n ? n : 1); if (!p) die("out of memory", 0); return p; }

/* ---- paths: names come from the image, so never let one leave outdir ---- */
static void check_name(const char *n)
{
    const char *p = n;
    if (!*n || *n == '/' || *n == '\\' || strchr(n, ':')) die("unsafe file name in image", n);
    while (*p) {
        size_t l = strcspn(p, "/\\");
        if ((l == 2 && !strncmp(p, "..", 2)) || (l == 1 && *p == '.') || !l) die("unsafe file name in image", n);
        p += l; if (*p) p++;
    }
}
static int mkdir1(const char *p)
{
#ifdef _WIN32
    return _mkdir(p);
#else
    return mkdir(p, 0755);
#endif
}
static void mkparents(char *path, size_t from)
{
    for (char *p = path + from; *p; p++)
        if (*p == '/') { *p = 0; mkdir1(path); *p = '/'; }
}
static FILE *create(const char *dir, const char *name)
{
    static char path[8192]; FILE *f; size_t n = strlen(dir);
    if (*name) check_name(name);
    if (snprintf(path, sizeof path, "%s/%s", dir, name) >= (int)sizeof path) die("path too long", name);
    for (char *p = path + n; *p; p++) if (*p == '\\') *p = '/';
    mkparents(path, n);
    if (!(f = fopen(path, "wb"))) die("cannot create", path);
    return f;
}
static void put(FILE *f, const void *b, size_t n){ if (fwrite(b, 1, n, f) != n) die("write failed (disk full?)", 0); }
static void done(FILE *f){ if (fclose(f)) die("write failed (disk full?)", 0); }

/* ---- sector access ---- */
static FILE *img; static u32 sect_size, sect_off, nsect;
static void sector(u32 n, u8 *b)
{
    if (n >= nsect) die("the disc image is cut short", 0);
    if (fseek64(img, (int64_t)n * sect_size + sect_off, SEEK_SET) || fread(b, 1, 2048, img) != 2048)
        die("cannot read the disc image", 0);
}
static size_t zip_out(void *f, mz_uint64 ofs, const void *b, size_t n){ (void)ofs; return fwrite(b, 1, n, f); }
static int has_ext(const char *n, const char *e)
{
    size_t a = strlen(n), b = strlen(e);
    if (a < b) return 0;
    for (n += a - b; *e; n++, e++) if (tolower((u8)*n) != *e) return 0;
    return 1;
}
static void open_image(const char *path, const char *out)
{
    static const u8 sync[12] = {0,255,255,255,255,255,255,255,255,255,255,0};
    u8 h[16], b[2048]; int64_t size;
    if (!(img = fopen(path, "rb"))) die("cannot open", path);
    if (fread(h, 1, 16, img) != 16) die("file is empty or too short", path);
    if (!memcmp(h, "PK\3\4", 4)) {
        mz_zip_archive z; mz_zip_archive_file_stat st, best; int found = 0; FILE *t;
        memset(&z, 0, sizeof z);
        fclose(img);
        if (!(img = fopen(path, "rb")) || !mz_zip_reader_init_cfile(&z, img, 0, 0)) die("damaged zip file", path);
        for (u32 i = 0; i < mz_zip_reader_get_num_files(&z); i++)
            if (mz_zip_reader_file_stat(&z, i, &st) && !st.m_is_directory &&
                (has_ext(st.m_filename, ".img") || has_ext(st.m_filename, ".iso") || has_ext(st.m_filename, ".bin")) &&
                (!found || st.m_uncomp_size > best.m_uncomp_size)) { best = st; found = 1; }
        if (!found) die("no .img, .bin or .iso inside", path);
        snprintf(tmpfile_path, sizeof tmpfile_path, "%s.unzip.tmp", out);
        if (!(t = fopen(tmpfile_path, "wb+"))) die("cannot create", tmpfile_path);
        if (!mz_zip_reader_extract_to_callback(&z, best.m_file_index, zip_out, t, 0) || fflush(t))
            die("could not unzip the image (damaged zip or disk full)", path);
        mz_zip_reader_end(&z); fclose(img); img = t;
        rewind(img);
        if (fread(h, 1, 16, img) != 16) die("file is empty or too short", path);
    }
    if (!memcmp(h, sync, 12)) {
        sect_size = 2352;
        if (h[15] == 1) sect_off = 16; else if (h[15] == 2) sect_off = 24; else die("unknown sector mode", path);
    } else { sect_size = 2048; sect_off = 0; }
    fseek64(img, 0, SEEK_END); size = ftell64(img); nsect = (u32)(size / sect_size);
    sector(16, b);
    if (memcmp(b + 1, "CD001", 5)) die("not a CD image", path);
    /* the volume size catches a half-copied image */
    if (nsect + 150 < r32(b + 80)) die("the disc image is cut short", path);
}

/* ---- ISO 9660 / Joliet ---- */
typedef void (*filefn)(const char *name, u32 lba, u32 size, void *ctx);
static void walk(u32 lba, u32 len, const char *prefix, int joliet, int depth, filefn fn, void *ctx)
{
    u32 n = (len + 2047) / 2048; u8 *d;
    if (depth > 16 || n > 4096) die("damaged directory in the image", 0);
    d = xmalloc((size_t)n * 2048);
    for (u32 i = 0; i < n; i++) sector(lba + i, d + i * 2048);
    for (u32 p = 0; p < n * 2048; ) {
        u8 *e = d + p, nl; char name[1024]; size_t o;
        if (!e[0]) { p = (p / 2048 + 1) * 2048; continue; }
        if (e[0] < 34 || p + e[0] > n * 2048 || 33 + e[32] > e[0]) die("damaged directory in the image", 0);
        nl = e[32]; p += e[0];
        if (nl == 1 && e[33] < 2) continue;
        o = snprintf(name, sizeof name, "%s", prefix);
        if (o + nl + 2 > sizeof name) die("path too long in the image", 0);
        for (int i = 0; i < nl; i += joliet ? 2 : 1) {
            u8 c = joliet ? e[34 + i] : e[33 + i];
            if (joliet && e[33 + i]) c = '_';
            if (c == ';') break;
            name[o++] = c;
        }
        name[o] = 0;
        if (e[25] & 2) { name[o++] = '/'; name[o] = 0; walk(r32(e + 2), r32(e + 10), name, joliet, depth + 1, fn, ctx); }
        else fn(name, r32(e + 2), r32(e + 10), ctx);
    }
    free(d);
}
static void walk_disc(filefn fn, void *ctx)
{
    u8 b[2048], root[34] = {0}; int joliet = 0;
    for (u32 s = 16; s < 64; s++) {
        sector(s, b);
        if (b[0] == 255) break;
        if (b[0] == 1 && !root[0]) memcpy(root, b + 156, 34);
        if (b[0] == 2 && b[88] == 0x25 && b[89] == 0x2f) { memcpy(root, b + 156, 34); joliet = 1; }
    }
    walk(r32(root + 2), r32(root + 10), "", joliet, 0, fn, ctx);
}
static int nfiles;
static void copy_file(const char *name, u32 lba, u32 size, void *dir)
{
    u8 b[2048]; FILE *f = create(dir, name);
    for (; size; lba++) { u32 n = size < 2048 ? size : 2048; sector(lba, b); put(f, b, n); size -= n; }
    done(f); nfiles++;
}

int main(int argc, char **argv)
{
    if (argc != 3) { fprintf(stderr, "usage: cdfiles <image .iso/.img/.bin/.zip> <outdir>\n"); return 2; }
    open_image(argv[1], argv[2]);
    mkdir1(argv[2]); walk_disc(copy_file, argv[2]);
    printf("%d files\n", nfiles);
    fclose(img); if (*tmpfile_path) remove(tmpfile_path);
    return 0;
}
