## Image raster dimensions and backend texture handle.

import ../backend/image_data

type
  ImageLoaderBase* = ref object of RootObj

  ImageInfo* = object
    data*: ImageData
    width*: int
    height*: int
    loader*: ImageLoaderBase
