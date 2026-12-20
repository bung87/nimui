## DOM backend image representation: a URL the browser can decode (blob:/data:/http:) plus intrinsic size.
type
  ImageData* = ref object of RootObj
    url*: string
    width*: int
    height*: int

proc newImageData*(url: string, width, height: int): ImageData =
  ImageData(url: url, width: width, height: height)
