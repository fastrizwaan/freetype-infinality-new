/* 16 threads, own library each, start together so the env parsing races; compare pixel hashes */
#include <ft2build.h>
#include FT_FREETYPE_H
#include <pthread.h>
#include <stdio.h>
static char**F;static int n;static pthread_barrier_t B;static unsigned long H[16];static long R[16];
static void*w(void*p){long i=(long)p;FT_Library l;unsigned long h=5381;pthread_barrier_wait(&B);FT_Init_FreeType(&l);
 for(int k=0;k<n;k++){FT_Face a;if(FT_New_Face(l,F[k],0,&a))continue;for(int s=9;s<20;s++){FT_Set_Pixel_Sizes(a,0,s);for(int c=33;c<127;c++)for(int m=0;m<4;m+=3){if(FT_Load_Char(a,c,FT_LOAD_TARGET_LIGHT)||FT_Render_Glyph(a->glyph,m))continue;R[i]++;FT_Bitmap*b=&a->glyph->bitmap;for(unsigned y=0;y<b->rows;y++)for(unsigned x=0;x<b->width;x++)h=h*33+b->buffer[(long)y*b->pitch+x];}}FT_Done_Face(a);}
 FT_Done_FreeType(l);H[i]=h;return 0;}
int main(int c,char**v){F=v+1;n=c-1;pthread_t t[16];pthread_barrier_init(&B,0,16);for(long i=0;i<16;i++)pthread_create(t+i,0,w,(void*)i);int bad=0;for(int i=0;i<16;i++)pthread_join(t[i],0);for(int i=1;i<16;i++)bad+=H[i]!=H[0];printf("hash=%lx rendered/thread=%ld mismatching threads=%d\n",H[0],R[0],bad);return bad;}
