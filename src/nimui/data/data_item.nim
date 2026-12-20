## Interface for observable data items contained within a DataSource.

type
  IDataItem* = ref object of RootObj
    onDataSourceChanged*: proc() {.closure.}
