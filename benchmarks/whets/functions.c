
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

/**
 * Converts a long long integer to a null-terminated string.
 * @param val The long long value to convert.
 * @param buf The character buffer to store the result.
 * @return A pointer to the resulting string (buf).
 */
char* long_long_to_str(unsigned long long val, char* buf) 
{
    char* ptr = buf;
    char* start = buf;
    unsigned long long uval;

    // 1. Handle negative numbers
    if (val < 0) {
        *ptr++ = '-';
        start++; // Move start pointer so we don't reverse the '-' sign
        uval = (unsigned long long)-(val + 1) + 1; // Safe way to handle LLONG_MIN
    } else {
        uval = (unsigned long long)val;
    }

    // 2. Extract digits in reverse order
    do {
        *ptr++ = (char)((uval % 10) + '0');
        uval /= 10;
    } while (uval > 0);

    // Terminate the string
    *ptr = '\0';

    // 3. Reverse the digits in place
    char* end = ptr - 1;
    while (start < end) {
        char tmp = *start;
        *start = *end;
        *end = tmp;
        start++;
        end--;
    }

    return buf;
}

/**
 * Converts a float to a string with a specified precision.
 * @param val The float value to convert.
 * @param buf The buffer to store the result.
 * @param precision How many digits to show after the decimal point.
 * @return A pointer to the buffer.
 */
char* float_to_str(float val, char* buf, int precision) 
{
    char* ptr = buf;

    // 1. Handle negative numbers
    if (val < 0) {
        *ptr++ = '-';
        val = -val;
    }

    // 2. Extract the integer part
    long long int_part = (long long)val;
    float diff = val - (float)int_part;

    // Use our integer-to-string logic for the whole number portion
    // We pass ptr to continue writing where we left off
    long_long_to_str(int_part, ptr);
    
    // Move ptr to the end of the newly written integer string
    while (*ptr != '\0') ptr++;

    // 3. Handle the fractional part
    if (precision > 0) {
        *ptr++ = '.'; // Add decimal point

        while (precision--) {
            diff *= 10;
            int digit = (int)diff;
            *ptr++ = (char)(digit + '0');
            diff -= (float)digit;
        }
    }

    *ptr = '\0';
    return buf;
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