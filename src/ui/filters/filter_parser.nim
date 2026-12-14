## Instantiates and parses filter specifications from variant arguments.

import ../util/variant
import ./filter
import ../styles/css_filters

proc parseFilter*(filterDetails: var seq[Variant]): Filter =
  if filterDetails.len == 0:
    return nil

  let filterName = filterDetails[0].toString()
  filterDetails.delete(0)

  if not hasCssFilter(filterName):
    return nil

  let ctor = getCssFilter(filterName)
  result = ctor()
  result.parse(filterDetails)
