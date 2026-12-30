extends RefCounted
static var library={}
static func sheet(key):
    if library.has(key): return library[key]
    var im=Image.new()
    var result=im.load_webp_from_buffer(FileAccess.get_file_as_bytes("res://Symphony/"+key+".bin"))
    if result!=OK: return null
    im.generate_mipmaps()
    library[key]=ImageTexture.create_from_image(im)
    return library[key]

static func frame(key,i):
    var id=key+str(i)
    if library.has(id): return library[id]
    var tex=AtlasTexture.new()
    tex.atlas=sheet(key)
    tex.filter_clip=true
    if key=="lead":
        var row=int(i/3.0)
        var x=[[0,423,841,1254],[0,423,841,1254],[0,391,840,1254]][row]
        var y=[0,376,740,1254]
        tex.region=Rect2(x[i%3]+2,y[row]+1,x[i%3+1]-x[i%3]-4,y[row+1]-2-y[row])
    else:
        var x=[0,312,618,931,1254]
        var y=[0,313,628,936,1254]
        var row=int(i/4.0)
        tex.region=Rect2(x[i%4]+2,y[row]+2,x[i%4+1]-x[i%4]-4,y[row+1]-4-y[row])
    library[id]=tex
    return tex
