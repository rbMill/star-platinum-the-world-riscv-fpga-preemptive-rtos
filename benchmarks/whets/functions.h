#ifndef FUNCTIONS_H
#define FUNCTIONS_H

int send_string(char * c);
// static inline unsigned int readcycleh (void); 
// static inline unsigned int readcycle (void);
// static inline unsigned long long readcycle64 (void);
// static inline unsigned long long readinstret64 (void);

static inline unsigned int readcycleh (void) 
{
    unsigned int hi;
    asm volatile ("rdcycleh %0" : "=r"(hi));
    return hi;
}

static inline unsigned int readcycle (void) 
{
    unsigned int lo;
    asm volatile ("rdcycle %0" : "=r"(lo));
    return lo;
}

static inline unsigned long long readcycle64 (void) 
{
    unsigned int hi, lo, hi2;
    do {
        hi  = readcycleh();
        lo  = readcycle();
        hi2 = readcycleh();
    } while ( hi != hi2 );
    return ((unsigned long long)hi << 32) | lo;
}

static inline unsigned long long readinstret64 (void)
{
    unsigned int lo, hi;
    asm volatile ("rdinstret %0" : "=r"(lo));
    asm volatile ("rdinstreth %0" : "=r"(hi));
    return ((unsigned long long)hi << 32) | lo;
}



#endif