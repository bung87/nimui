## Resource retrieval system reading image surfaces via Pixie and font definitions.

import std/os
import pixie
import ../../../assets/image_info
import ../../../assets/font_info
import ../../image_data
import ../../font_data

type
  AssetsBase* = ref object of RootObj

proc newAssetsBase*(): AssetsBase =
  AssetsBase()

method getTextDelegate*(self: AssetsBase, resourceId: string): string {.base.} =
  if fileExists(resourceId): readFile(resourceId) else: ""

proc getText*(self: AssetsBase, resourceId: string): string = self.getTextDelegate(resourceId)

method imageFromFile*(self: AssetsBase, filename: string, callback: proc(info: ImageInfo) {.closure.}) {.base.} =
  if not fileExists(filename):
    callback(ImageInfo())
    return
  try:
    let pixImg = decodeImageSized(readFile(filename))
    let imgData = newImageData(pixImg)
    callback(ImageInfo(data: imgData, width: pixImg.width, height: pixImg.height))
  except PixieError, IOError:
    callback(ImageInfo())

method imageFromBytes*(self: AssetsBase, bytes: string, callback: proc(info: ImageInfo) {.closure.}) {.base.} =
  try:
    let pixImg = decodeImageSized(bytes)
    let imgData = newImageData(pixImg)
    callback(ImageInfo(data: imgData, width: pixImg.width, height: pixImg.height))
  except PixieError, IOError:
    callback(ImageInfo())

method imageToBytes*(self: AssetsBase, format: string, imageInfo: ImageInfo, callback: proc(bytes: string) {.closure.}) {.base.} =
  if imageInfo.data.isNil or imageInfo.data.image.isNil:
    callback("")
    return
  let pixImg = imageInfo.data.image
  case format
  of "png": callback(encodeImage(pixImg, PngFormat))
  of "bmp": callback(encodeImage(pixImg, BmpFormat))
  of "qoi": callback(encodeImage(pixImg, QoiFormat))
  else: callback(encodeImage(pixImg, PngFormat))

method getFontInternal*(self: AssetsBase, resourceId: string, callback: proc(info: FontInfo) {.closure.}) {.base.} =
  if not fileExists(resourceId):
    callback(FontInfo(name: resourceId, data: nil))
    return
  try:
    let tf = readTypeface(resourceId)
    let fd = newFontData(resourceId, tf)
    callback(FontInfo(name: resourceId, data: fd))
  except PixieError, IOError:
    callback(FontInfo(name: resourceId, data: nil))
