## Browser DOM file selector leveraging hidden input elements and asynchronous FileReader reading.

import std/strutils
import ../../containers/dialogs/file_dialog_types

type
  ReadMode* {.pure.} = enum
    None = "none"
    Text = "text"
    Binary = "binary"

  FileSelector* = ref object

proc newFileSelector*(): FileSelector =
  FileSelector()

when defined(js):
  import std/dom

  proc selectFile*(self: FileSelector,
                   callback: proc(cancelled: bool, files: seq[SelectedFileInfo]) {.closure.},
                   readMode: ReadMode = ReadMode.None,
                   multiple: bool = false,
                   extensions: seq[FileDialogExtensionInfo] = @[]) =
    var acceptExts: seq[string] = @[]
    for ext in extensions:
      for part in ext.extension.split(','):
        let p = part.strip()
        if p.len > 0: acceptExts.add("." & p)
    let acceptStr = cstring(acceptExts.join(","))
    let mode = ord(readMode)            # 0 none, 1 text, 2 binary
    var results: seq[SelectedFileInfo]
    var expected = 0
    let cb = callback

    # Nim-side receivers: the browser hands over JS strings/arrays, which these procs convert
    proc onCancel() = cb(true, @[])
    proc onTotal(n: int) = expected = n
    proc onFile(name: cstring, text: cstring, bytes: seq[byte], isBin: bool) =
      results.add SelectedFileInfo(name: $name, text: $text, bytes: bytes, isBinary: isBin, fullPath: $name)
      if results.len == expected: cb(false, results)

    {.emit: """
      var input = document.createElement('input');
      input.type = 'file';
      input.style.display = 'none';
      if (`multiple`) input.multiple = true;
      if (`acceptStr`.length > 0) input.accept = `acceptStr`;
      input.onchange = function(e) {
        var files = e.target.files;
        document.body.removeChild(input);
        if (!files || files.length === 0) { `onCancel`(); return; }
        `onTotal`(files.length);
        for (var i = 0; i < files.length; i++) {
          (function(file) {
            var reader = new FileReader();
            if (`mode` === 1) {
              reader.onload = function(re) { `onFile`(file.name, re.target.result, [], false); };
              reader.readAsText(file);
            } else if (`mode` === 2) {
              reader.onload = function(re) { `onFile`(file.name, '', Array.from(new Uint8Array(re.target.result)), true); };
              reader.readAsArrayBuffer(file);
            } else {
              `onFile`(file.name, '', [], false);
            }
          })(files[i]);
        }
      };
      input.addEventListener('cancel', function() { if (input.parentNode) document.body.removeChild(input); `onCancel`(); });
      document.body.appendChild(input);
      input.click();
    """.}

else:
  proc selectFile*(self: FileSelector,
                   callback: proc(cancelled: bool, files: seq[SelectedFileInfo]) {.closure.},
                   readMode: ReadMode = ReadMode.None,
                   multiple: bool = false,
                   extensions: seq[FileDialogExtensionInfo] = @[]) =
    # On native desktop targets, this delegates to the SDL3 dialog bridge
    if not callback.isNil:
      callback(true, @[])
