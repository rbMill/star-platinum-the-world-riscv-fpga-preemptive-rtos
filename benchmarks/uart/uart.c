#include "uart.h"


int send_string(char * c)
{
    char * s = c;
    register char ch;

    while (*UART_WSPACE_PTR != 0x80);

    while (ch = *s) 
    {
        *(UART_W_PTR) = ch;
        if (ch == '\n') *(UART_W_PTR) = '\r';
        s++;
    }

    return s - c;
}