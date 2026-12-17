#ifndef SDK_INTR_H
#define SDK_INTR_H

typedef void (*intr_vector_table[256])(void);

#define TBR_INIT 0x000FFC00
#define BASE_OFFSET 0x3FC
#define INTR_OFFSET(n) (BASE_OFFSET - (4U * (n)))
#define INTR_ADDR(n)   (TBR_INIT + INTR_OFFSET(n))


#define intr_table_flash ((intr_vector_table *)INTR_ADDR(0))

#endif