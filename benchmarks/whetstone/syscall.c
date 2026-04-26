#include <stdint.h>
#include <errno.h>

#define UART_TX_ADDR      (*(volatile uint8_t *)0xF0000000u)
#define UART_STATUS_ADDR  (*(volatile uint8_t *)0xF0000006u)
// #define UART_MAX_SPACE    0x80u
#define UART_MAX_SPACE    0x00u

#undef errno
extern int errno;

// This helps malloc/sbrk know where RAM starts
extern char end; // Defined by linker script
static char *heap_ptr = &end;

static void uart_wait_ready(void) {
    while (UART_STATUS_ADDR != UART_MAX_SPACE) {
        /* busy wait */
    }
}

void uart_putchar(char c) {
    uart_wait_ready();
    UART_TX_ADDR = (uint8_t)c;
}

// void uart_putchar(char c) {
//     // Wait until there is space in the 128-byte FIFO
//     while (!(UART_STATUS_ADDR & UART_STATUS_TRDY)); 
//     UART_TX_ADDR = (uint8_t)c;
// }

int _write(int file, char *ptr, int len) {
    for (int i = 0; i < len; i++) {
        if (ptr[i] == '\n') uart_putchar('\r');
        uart_putchar(ptr[i]);
    }
    return len;
}

void * _sbrk(int incr) {
    char *prev_heap_ptr = heap_ptr;
    heap_ptr += incr;
    return (void *)prev_heap_ptr;
}

int _getpid(void) { return 1; }
int _kill(int pid, int sig) { errno = EINVAL; return -1; }

// Minimal stubs to satisfy the linker
int _close(int file) { return -1; }
int _fstat(int file, void *st) { return 0; }
int _isatty(int file) { return 1; }
int _lseek(int file, int ptr, int dir) { return 0; }
int _read(int file, char *ptr, int len) { return 0; }
void _exit(int status) { while(1); }