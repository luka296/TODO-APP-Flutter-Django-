import os,traceback
errors=0
for dirpath,dirs,files in os.walk('.'):
    for f in files:
        if f.endswith('.py'):
            path=os.path.join(dirpath,f)
            try:
                with open(path,'rb') as fh:
                    src=fh.read()
                compile(src, path, 'exec')
            except Exception:
                errors+=1
                print('ERROR in', path)
                traceback.print_exc()
if errors==0:
    print('No syntax errors')
else:
    print(errors,'files failed')
