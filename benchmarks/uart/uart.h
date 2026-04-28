#ifndef UART_LIBRARY_H
#define UART_LIBRARY_H

#define UART_W_PTR      ((volatile unsigned char *) 0xf0000000)
#define UART_WSPACE_PTR ((volatile unsigned char *) 0xf0000006)

int send_string(char* c);


#endif