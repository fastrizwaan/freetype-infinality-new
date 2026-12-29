/* fuzz SECONDS SEED fontlist : random glyph/size/mode/axes/transform, checks invariants */
#include <ft2build.h>
#include FT_FREETYPE_H
#include FT_MULTIPLE_MASTERS_H
#include FT_LCD_FILTER_H
#include FT_GLYPH_H
#include FT_OUTLINE_H
#include <stdio.h>
#include <stdlib.h>
#include <string.h>
#include <time.h>
int main(int c,char**v){double T=atof(v[1]);srand(atoi(v[2]));FT_Library l;FT_Init_FreeType(&l);char*F[9000];int n=0;char b[4096];FILE*f=fopen(v[3],"r");while(n<9000&&fgets(b,4096,f)){b[strcspn(b,"\n")]=0;F[n++]=strdup(b);}
 time_t t0=time(0);long g=0,rend=0,err=0,mut=0,faces=0;int off=atoi(v[2])%(n?n:1),k=0;
 static const int pp[]={1,3,5,6,7,8,9,10,11,12,13,14,15,16,17,18,19,20,21,22,24,29,33,48,72,100,101,160};
 while(difftime(time(0),t0)<T){FT_Face a;if(FT_New_Face(l,F[(off+k++)%n],0,&a))continue;faces++;
  if(FT_HAS_MULTIPLE_MASTERS(a)){FT_MM_Var*m;if(!FT_Get_MM_Var(a,&m)){FT_Fixed co[64];for(unsigned i=0;i<m->num_axis&&i<64;i++)co[i]=m->axis[i].minimum+(FT_Fixed)((m->axis[i].maximum-m->axis[i].minimum)*(rand()/(double)RAND_MAX));if(rand()%3)FT_Set_Var_Design_Coordinates(a,m->num_axis>64?64:m->num_axis,co);FT_Done_MM_Var(l,m);}}
  for(int r=0;r<6;r++){int p=pp[rand()%(sizeof pp/sizeof*pp)];if(FT_IS_SCALABLE(a)){if(FT_Set_Pixel_Sizes(a,rand()%5?0:1+rand()%60,p))continue;}else if(!a->num_fixed_sizes||FT_Select_Size(a,rand()%a->num_fixed_sizes))continue;
   FT_Matrix M={0x10000,0,0,0x10000};int tr=rand()%8;if(tr==0){M.xy=0x3333;}else if(tr==1){M.xx=0;M.xy=-0x10000;M.yx=0x10000;M.yy=0;}else if(tr==2){M.xx=M.yy=0x18000;}FT_Set_Transform(a,tr<3?&M:0,0);
   FT_Library_SetLcdFilter(l,rand()%3);
   for(int i=0;i<40&&a->num_glyphs;i++){int lf[]={FT_LOAD_TARGET_LIGHT,FT_LOAD_NO_HINTING,FT_LOAD_TARGET_NORMAL,FT_LOAD_TARGET_LCD,FT_LOAD_TARGET_MONO,FT_LOAD_FORCE_AUTOHINT,FT_LOAD_TARGET_LIGHT|FT_LOAD_NO_BITMAP|FT_LOAD_COLOR};FT_Render_Mode md[]={0,1,3,4,2,0,3};
    g++;if(FT_Load_Glyph(a,rand()%a->num_glyphs,lf[rand()%7])){err++;continue;}
    FT_GlyphSlot s=a->glyph;if(s->format!=FT_GLYPH_FORMAT_OUTLINE)continue;int np=s->outline.n_points;FT_Vector*sv=malloc(sizeof(FT_Vector)*(np+1));if(np)memcpy(sv,s->outline.points,np*sizeof*sv);
    if(rand()%4==0)FT_Outline_Translate(&s->outline,rand()%64,0),(np?memcpy(sv,s->outline.points,np*sizeof*sv):0);
    if(rand()%9==0){FT_Glyph gl;if(!FT_Get_Glyph(s,&gl)){FT_Vector o={rand()%64,rand()%64};FT_Glyph_To_Bitmap(&gl,md[rand()%7],&o,1);FT_Done_Glyph(gl);}}
    if(FT_Render_Glyph(s,md[rand()%7])){err++;free(sv);continue;}rend++;
    if(np&&memcmp(sv,s->outline.points,np*sizeof*sv)&&s->outline.n_points==np)mut++;
    unsigned sum=0;for(unsigned y=0;y<s->bitmap.rows;y++)for(int x=0;x<abs(s->bitmap.pitch);x++)sum+=s->bitmap.buffer[y*abs(s->bitmap.pitch)+x];if(sum==0xdeadbeef)puts("");
    free(sv);}}
  FT_Done_Face(a);}
 FT_Done_FreeType(l);for(int i=0;i<n;i++)free(F[i]);printf("style=%s faces=%ld glyphs=%ld rendered=%ld errors=%ld outline_mutated=%ld\n",getenv("INFINALITY_FT")?:"-",faces,g,rend,err,mut);fflush(stdout);return mut!=0;}
