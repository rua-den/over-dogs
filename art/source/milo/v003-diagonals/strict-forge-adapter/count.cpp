#include <cstdint>
#include <cmath>
extern "C" void best_count(const float* mean,const int64_t* x,const int64_t* y,
                           const uint8_t* color,int width,int64_t n,int shifts,
                           float threshold,int* output) {
 int best=-1, bx=0,by=0;
 for(int k=0;k<shifts;++k){
  for(int m=0;m<shifts;++m){
   int count=0;
   auto* xp=x+m*n; auto* yp=y+k*n;
   for(int64_t a=0;a<n;++a){
    auto* p=mean+3*(xp[a]+yp[a]*width);
    auto* q=color+3*a;
    float d=(std::fabs(p[0]-q[0])+std::fabs(p[1]-q[1]))+std::fabs(p[2]-q[2]);
    count+=d<threshold;
   }
   if(count>best){best=count;bx=m;by=k;}
  }
 }
 output[0]=best;output[1]=bx;output[2]=by;
}
