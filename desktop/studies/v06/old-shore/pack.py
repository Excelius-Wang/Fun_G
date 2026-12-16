import base64,pathlib,re,html.parser
path=pathlib.Path('card.html')
s=path.read_text()
def embed(m):
 t=pathlib.Path('stills/'+m[1]+'.png').read_bytes()
 assert t[:4]==b'\x89PNG'
 return 'data:image/png;base64,'+base64.b64encode(t).decode()
s,n=re.subn(r'@([a-z]+)@',embed,s)
assert n==5 and all('for='+k in s and 'id='+k in s and '#'+k+':checked' in s for k in ['one','two','three','four'])
html.parser.HTMLParser().feed(s)
pathlib.Path('Old-Shore.html').write_text(s)
print('validated',n,'embedded shots')
