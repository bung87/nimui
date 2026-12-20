## Random unique identifier generation routines.

import std/random

const RadixCharacters = [
  '0', '1', '2', '3', '4', '5', '6', '7', '8', '9',
  'A', 'B', 'C', 'D', 'E', 'F', 'G', 'H', 'I', 'J',
  'K', 'L', 'M', 'N', 'O', 'P', 'Q', 'R', 'S', 'T',
  'U', 'V', 'W', 'X', 'Y', 'Z',
  'a', 'b', 'c', 'd', 'e', 'f', 'g', 'h', 'i', 'j',
  'k', 'l', 'm', 'n', 'o', 'p', 'q', 'r', 's', 't',
  'u', 'v', 'w', 'x', 'y', 'z'
]

proc randomIntegerWithinRange*(minVal: int, maxVal: int): int {.inline.} =
  rand(minVal .. maxVal)

proc createRandomIdentifier*(length: int, radix: int = 61): string =
  let effectiveRadix = if radix > 61: 61 else: radix
  result = newString(length)
  for i in 0 ..< length:
    result[i] = RadixCharacters[rand(0 .. effectiveRadix)]

proc uuid*(): string =
  ## Generates a standard RFC 4122 version 4 compatible UUID.
  const specialChars = ['8', '9', 'A', 'B']
  result = newStringOfCap(36)
  result.add(createRandomIdentifier(8, 15))
  result.add('-')
  result.add(createRandomIdentifier(4, 15))
  result.add("-4")
  result.add(createRandomIdentifier(3, 15))
  result.add('-')
  result.add(specialChars[rand(0 .. 3)])
  result.add(createRandomIdentifier(3, 15))
  result.add('-')
  result.add(createRandomIdentifier(12, 15))
