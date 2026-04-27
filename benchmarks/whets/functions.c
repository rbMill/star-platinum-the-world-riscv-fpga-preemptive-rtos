
#define UART_W_PTR      ((volatile unsigned char *) 0xf0000000)
#define UART_WSPACE_PTR ((volatile unsigned char *) 0xf0000006) 

#include <sys/stat.h>
#include <unistd.h>
#include <errno.h>

// Required for _sbrk
extern char _end; // Defined in linker script [cite: 11]
static char *heap_ptr = &_end;

int send_string(char * c)
{
    char * s = c;
    register char ch;

    while (*UART_WSPACE_PTR != 0x80);

    while ((ch = *s)) 
    {
        *(UART_W_PTR) = ch;
        if (ch == '\n') *(UART_W_PTR) = '\r';
        s++;
    }

    return s - c;
}

void *_sbrk(ptrdiff_t incr) {
    char *prev_heap_ptr = heap_ptr;
    heap_ptr += incr;
    return (void *)prev_heap_ptr;
}

double __trunctfdf2(long double a) {
    return (double)a;
}

// Redirect standard library output to your UART function
int _write(int file, char *ptr, int len) {
    // You can call your existing send_string logic here
    for (int i = 0; i < len; i++) {
        // Implement single char write to your UART address if needed
    }
    return len;
}

// Minimal stubs to satisfy the linker
int _close(int file) { return -1; }
int _fstat(int file, struct stat *st) { st->st_mode = S_IFCHR; return 0; }
int _isatty(int file) { return 1; }
int _lseek(int file, int ptr, int dir) { return 0; }
int _read(int file, char *ptr, int len) { return 0; }
int _getpid(void) { return 1; }
int _kill(int pid, int sig) { errno = EINVAL; return -1; }
void _exit(int status) { while (1); }