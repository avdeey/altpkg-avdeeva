#include <rhash.h>
#include <stdio.h>
#include <string.h>
#include <ctype.h>
int main(void) {
char alg[32], arg[512], out[128];
unsigned id; unsigned char digest[64];
 while (fgets(arg,sizeof arg,stdin)) { char *sp=strchr(arg,32); if(!sp) continue; *sp++=0; strcpy(alg,arg); memmove(arg,sp,strlen(sp)+1);
 char *nl=strchr(arg,10); if(nl)*nl=0;
int b64 = isupper((unsigned char)alg[0]);
for (char *p=alg; *p; ++p) *p=tolower((unsigned char)*p);
id=!strcmp(alg,"md5")?RHASH_MD5:!strcmp(alg,"sha1")?RHASH_SHA1:!strcmp(alg,"sha256")?RHASH_SHA256:0;
if (!id) { fprintf(stderr,"unknown algorithm\\n"); continue; }
 if (arg[0] == 34) { size_t n=strlen(arg); if(n>1)arg[n-1]=0; rhash_msg(id,arg+1,strlen(arg+1),digest); }
else { FILE *f=fopen(arg,"rb"); if(!f){perror(arg);continue;} char data[65536]; size_t n=fread(data,1,sizeof data,f); fclose(f); rhash_msg(id,data,n,digest); }
 size_t outlen=rhash_print_bytes(out,digest,rhash_get_digest_size(id),b64?RHPR_BASE64:RHPR_HEX); out[outlen]=0; puts(out);
}
return 0;
}
