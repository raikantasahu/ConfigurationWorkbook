# The workbooks that New-ConfigurationWorkbooks.ps1 writes. Copy this file to
# Workbooks.psd1 in the same folder, and set the list there. Git ignores
# Workbooks.psd1.
#
# Each entry writes "<ItemTypeName> Configuration Workbook.xlsx" in
# OutputDirectory. A relative OutputDirectory is relative to this folder. A
# missing folder is created. An existing workbook is overwritten.
@{
    Workbooks = @(
        @{ ItemTypeName = 'Part';     OutputDirectory = 'C:\Workbooks\Part' }
        @{ ItemTypeName = 'Document'; OutputDirectory = 'C:\Workbooks\Document' }
        @{ ItemTypeName = 'CAD';      OutputDirectory = '..\output' }
    )
}
