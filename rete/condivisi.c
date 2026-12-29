/* condivisi.so - si carica nel wineserver del Wine di Travaso.

   Windows vieta di aprire "in esclusiva" un file aperto da altri, e di cancellare
   quello che altri usano. Wine lo fa rispettare solo dentro lo stesso computer:
   con un archivio Access su un server, un PC cancellava il file dei blocchi (.ldb)
   che l'altro stava usando, e si perdevano modifiche.

   Qui, solo per i file su cartelle di rete Windows (cifs), ogni apertura dichiara
   al server cosa fa e cosa vieta, con blocchi su byte lontanissimi dai dati. Gli
   altri PC con Travaso li controllano prima di aprire.

   APRI e' il numero della richiesta "apri file" nel protocollo di quella versione di
   Wine (TRAVASO_APRI, 44 per la 11.0). Senza, si proteggono solo le cancellazioni.

   gcc -shared -fPIC -O2 -s -o condivisi.so condivisi.c */
#define _GNU_SOURCE
#include <dlfcn.h>
#include <errno.h>
#include <fcntl.h>
#include <stdarg.h>
#include <stdlib.h>
#include <string.h>
#include <strings.h>
#include <sys/stat.h>
#include <sys/vfs.h>
#include <time.h>
#include <unistd.h>

#define BASE 0x7ffffffffffe0000LL
/* Leggere, scrivere, cancellare. In quest'ordine l'apertura piu' comune (legge e scrive,
   vieta solo di cancellare) controlla tre byte vicini e ne prende altri tre vicini:
   due domande al server invece di nove. */
enum { TURNO, VIETA_L, VIETA_S, USA_C, USA_L, USA_S, VIETA_C };
#define MAXFD 65536

static unsigned int rich[16];        /* l'ultima richiesta ricevuta */
static int compagno[MAXFD];          /* fd + 1 di chi tiene i blocchi */
static unsigned int apri;

static int (*v_open)(const char *, int, ...);
static int (*v_close)(int);
static int (*v_unlink)(const char *);
static int (*v_rename)(const char *, const char *);
static ssize_t (*v_read)(int, void *, size_t);

__attribute__((constructor)) static void inizio(void)
{
    const char *s = getenv("TRAVASO_APRI");
    for (apri = 0; s && *s >= '0' && *s <= '9'; s++) apri = apri * 10 + *s - '0';
    v_open = dlsym(RTLD_NEXT, "open");
    v_close = dlsym(RTLD_NEXT, "close");
    v_unlink = dlsym(RTLD_NEXT, "unlink");
    v_rename = dlsym(RTLD_NEXT, "rename");
    v_read = dlsym(RTLD_NEXT, "read");
    unsetenv("LD_PRELOAD");          /* i programmi avviati dopo non c'entrano */
}

ssize_t read(int fd, void *b, size_t n)
{
    ssize_t r = v_read(fd, b, n);
    if (n == sizeof(rich) && r == (ssize_t)n) memcpy(rich, b, n);
    return r;
}

static int cifs(const char *p)
{
    struct statfs s;
    char d[4096];
    char *b;
    if (statfs(p, &s) == -1)
    {
        if (errno != ENOENT || strlen(p) >= sizeof(d)) return 0;
        strcpy(d, p);
        if (!(b = strrchr(d, '/'))) strcpy(d, ".");
        else if (b == d) b[1] = 0;
        else *b = 0;
        if (statfs(d, &s) == -1) return 0;
    }
    return (unsigned int)s.f_type == 0xff534d42u || (unsigned int)s.f_type == 0xfe534d42u;
}

/* Wine chiama i file ".../dosdevices/w:/...": il disco si chiede al server una volta
   ogni tanto, non a ogni apertura. */
static int in_rete(const char *p)
{
    static time_t visto[26];
    struct timespec t;
    const char *b = strstr(p, "/dosdevices/");
    char d[4096];
    int k;
    if (!b || b[12] < 'a' || b[12] > 'y' || strncmp(b + 13, ":/", 2)) return cifs(p);
    k = b[12] - 'a';
    clock_gettime(CLOCK_MONOTONIC, &t);
    if (visto[k] && t.tv_sec - visto[k] < 10) return 1;
    if ((size_t)(b - p) + 16 > sizeof(d)) return cifs(p);
    memcpy(d, p, b - p + 15);
    d[b - p + 15] = 0;
    if (cifs(d)) { visto[k] = t.tv_sec; return 1; }
    visto[k] = 0;
    return cifs(p);
}

static int finisce(const char *p, const char *e)
{
    size_t a = strlen(p), b = strlen(e);
    return a >= b && !strcasecmp(p + a - b, e);
}

/* Programmi e librerie si leggono e basta: non serve rallentarli. */
static int da_saltare(const char *p)
{
    return finisce(p, ".exe") || finisce(p, ".dll") || finisce(p, ".ocx") || finisce(p, ".prg");
}

/* 0 = fatto, 1 = occupato, -1 = qui i blocchi non funzionano */
static int blocca(int fd, int tipo, int byte, int quanti)
{
    struct flock l;
    memset(&l, 0, sizeof(l));
    l.l_type = tipo;
    l.l_whence = SEEK_SET;
    l.l_start = BASE + byte;
    l.l_len = quanti;
    if (fcntl(fd, F_OFD_SETLK, &l) == 0) return 0;
    return (errno == EAGAIN || errno == EACCES || errno == EDEADLK) ? 1 : -1;
}

/* C'e' qualcuno? Si prova a prenderlo tutto per se' e lo si lascia subito. */
static int occupato(int fd, int byte, int quanti)
{
    int r = blocca(fd, F_WRLCK, byte, quanti);
    if (r == 0) blocca(fd, F_UNLCK, byte, quanti);
    return r == 1;
}

static void pausa(void)
{
    struct timespec t = { 0, 2000000 };
    nanosleep(&t, NULL);
}

static long long millesimi(void)
{
    struct timespec t;
    clock_gettime(CLOCK_MONOTONIC, &t);
    return t.tv_sec * 1000LL + t.tv_nsec / 1000000;
}

static int turno(int fd)
{
    int i, r = 1;
    for (i = 0; i < 250 && (r = blocca(fd, F_WRLCK, TURNO, 1)) == 1; i++) pausa();
    return r;
}

static int apri_compagno(const char *p)
{
    struct stat s;
    int fd = v_open(p, O_RDWR | O_CLOEXEC | O_NONBLOCK);
    if (fd != -1 && fstat(fd, &s) == 0 && !S_ISREG(s.st_mode)) { v_close(fd); errno = EISDIR; fd = -1; }
    return fd;
}

/* Il file aperto e' ancora quello che porta quel nome, o intanto un altro PC l'ha tolto? */
static int ancora_lui(int fd, const char *p)
{
    struct stat a, b;
    return fstat(fd, &a) == 0 && stat(p, &b) == 0 && a.st_ino == b.st_ino && a.st_dev == b.st_dev;
}

/* Dichiara questa apertura. 0 = va bene, 1 = vietata da un altro, 2 = un altro lo sta
   cancellando, o ha appena finito: dura un attimo, conviene riprovare (anche Windows aspetta un poco). */
static int dichiara(int fd, unsigned int acc, unsigned int con, unsigned int opz)
{
    static const char USA[3] = { USA_L, USA_S, USA_C }, VIETA[3] = { VIETA_L, VIETA_S, VIETA_C };
    char controlla[8] = { 0 }, prendi[8] = { 0 };
    int usa[3], i, k, r;
    usa[0] = (acc & 0xb0000021) != 0;
    usa[1] = (acc & 0x50000006) != 0;
    usa[2] = (acc & 0x10010000) != 0 || (opz & 0x1000);
    if (!usa[0] && !usa[1] && !usa[2]) return 0;     /* guarda solo data e grandezza */
    for (i = 0; i < 3; i++)
    {
        if (usa[i]) controlla[(int)VIETA[i]] = prendi[(int)USA[i]] = 1;
        if (!(con & (1u << i))) controlla[(int)USA[i]] = prendi[(int)VIETA[i]] = 1;
    }
    r = turno(fd);
    if (r) return r == 1;
    for (i = 1; i < 7 && !r; i = k + 1)
    {
        for (k = i; controlla[k]; k++) ;
        if (k > i && occupato(fd, i, k - i)) r = 2;
    }
    /* Chi vieta davvero e' ancora li'? Se no era una cancellazione, o ha appena finito. */
    for (i = 1; r == 2 && i < 7; i++)
        if (controlla[i] && i != USA_C && occupato(fd, i, 1)) r = 1;
    for (i = 1; i < 7 && !r; i = k + 1)
    {
        for (k = i; prendi[k]; k++) ;
        if (k > i) blocca(fd, F_RDLCK, i, k - i);
    }
    blocca(fd, F_UNLCK, TURNO, 1);
    return r;
}

int open(const char *p, int f, ...)
{
    va_list a;
    int m, fd, c, e, no;
    long long fine = 0;
    va_start(a, f);
    m = va_arg(a, int);
    va_end(a);
    if (!apri || rich[0] != apri || (f & O_DIRECTORY) || da_saltare(p) || !in_rete(p)) return v_open(p, f, m);
    /* Access vede il suo file dei blocchi, e un attimo dopo l'altro PC lo toglie: se
       invece di trovarlo lo si ricrea vuoto, per lui e' come aprire per primo. */
    if ((finisce(p, ".ldb") || finisce(p, ".laccdb")) && (rich[3] & 0x50000006))
    {
        f |= O_CREAT;
        m |= 0600;
    }
    for (;;)
    {
        no = 0;
        c = apri_compagno(p);
        if (c == -1 && (errno == EISDIR || errno == EACCES || errno == EPERM || errno == EROFS))
            return v_open(p, f, m);  /* cartella, o sola lettura */
        if (c != -1 && (no = dichiara(c, rich[3], rich[4], rich[6]))) { fd = -1; e = ETXTBSY; }
        else
        {
            fd = v_open(p, f, m);
            e = errno;
            if (fd != -1 && c == -1 && (c = apri_compagno(p)) != -1 &&
                (no = dichiara(c, rich[3], rich[4], rich[6])))
            {
                v_close(fd);
                fd = -1;
                e = ETXTBSY;
            }
        }
        /* Tolto da un altro PC proprio adesso: si ricomincia, su quello nuovo. */
        if (fd == -1 ? no == 2 ||
                ((f & O_CREAT) && (e == ENOENT || e == EINVAL || e == EIO || e == EBUSY)) : c == -1 || !ancora_lui(c, p))
        {
            if (!fine) fine = millesimi() + 500;
            if (millesimi() > fine) break;
            if (fd != -1) v_close(fd);
            if (c != -1) v_close(c);
            pausa();
            continue;
        }
        break;
    }
    if (fd == -1)
    {
        if (c != -1) v_close(c);
        errno = e;                   /* ETXTBSY per Wine: file usato da un altro */
        return -1;
    }
    if (c != -1)
    {
        if (fd < MAXFD) compagno[fd] = c + 1;
        else v_close(c);
    }
    return fd;
}

int close(int fd)
{
    int c = 0, r, e;
    if (fd >= 0 && fd < MAXFD) { c = compagno[fd]; compagno[fd] = 0; }
    r = v_close(fd);
    if (c) { e = errno; v_close(c - 1); errno = e; }
    return r;
}

/* Prende il turno sul file che sta per sparire. -2 = un altro computer lo tiene e non
   ha dato il permesso; -1 = niente da proteggere; altrimenti il file da chiudere dopo,
   cosi' chi lo apre in questo istante aspetta e poi si accorge che non c'e' piu'. */
static int prenota(const char *p)
{
    int fd;
    if (!in_rete(p) || (fd = apri_compagno(p)) == -1) return -1;
    if (turno(fd) == 0 && occupato(fd, VIETA_C, 1)) { v_close(fd); return -2; }
    return fd;
}

int unlink(const char *p)
{
    int r, e, c = prenota(p);
    if (c == -2) { errno = EBUSY; return -1; }
    r = v_unlink(p);
    e = errno;
    if (c != -1) v_close(c);
    errno = e;
    return r;
}

int rename(const char *da, const char *a)
{
    int r, e, c = prenota(a);
    if (c == -2) { errno = EBUSY; return -1; }
    r = v_rename(da, a);
    e = errno;
    if (c != -1) v_close(c);
    errno = e;
    return r;
}
