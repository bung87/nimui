## Parsing engines for localization assets in .properties, .csv, and .tsv formats.

import std/[strutils, tables]

type
  LocaleParser* = ref object of RootObj

method parse*(self: LocaleParser, data: string): Table[string, string] {.base.} =
  initTable[string, string]()

type
  PropertiesParser* = ref object of LocaleParser

method parse*(self: PropertiesParser, data: string): Table[string, string] =
  result = initTable[string, string]()
  for rawLine in data.splitLines():
    let line = rawLine.strip()
    if line.len == 0 or line.startsWith('#'): continue
    let eqIdx = line.find('=')
    if eqIdx != -1:
      let key = line[0 ..< eqIdx].strip()
      let val = line[eqIdx + 1 .. ^1].strip()
      result[key] = val

type
  CSVParser* = ref object of LocaleParser

method parse*(self: CSVParser, data: string): Table[string, string] =
  result = initTable[string, string]()
  for rawLine in data.splitLines():
    let line = rawLine.strip()
    if line.len == 0 or line.startsWith('#'): continue
    let semiIdx = line.find(';')
    if semiIdx != -1:
      let key = line[0 ..< semiIdx].strip()
      let val = line[semiIdx + 1 .. ^1].strip()
      result[key] = val

type
  TSVParser* = ref object of LocaleParser

method parse*(self: TSVParser, data: string): Table[string, string] =
  result = initTable[string, string]()
  for rawLine in data.splitLines():
    let line = rawLine.strip()
    if line.len == 0 or line.startsWith('#'): continue
    let tabIdx = line.find('\t')
    if tabIdx != -1:
      let key = line[0 ..< tabIdx].strip()
      let val = line[tabIdx + 1 .. ^1].strip()
      result[key] = val
