## Font metadata and backend handle descriptor.

import ../backend/font_data

type
  FontInfo* = object
    name*: string
    data*: FontData
