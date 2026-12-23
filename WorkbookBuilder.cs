using ClosedXML.Excel;
using ConfigWorkbook.Sheets;
using DocumentFormat.OpenXml.Office2021.MipLabelMetaData;
using DocumentFormat.OpenXml.Packaging;

namespace ConfigWorkbook;

/// <summary>
/// Builds the configuration workbook of one ItemType. The sheets and their sections follow the
/// sample "CAD Configuration Workbook.xlsx". SheetFactory gives the sheets, in workbook order.
/// </summary>
internal sealed class WorkbookBuilder
{
    private readonly SqlRunner _sql;
    private readonly string _itemTypeId;
    private readonly SensitivityLabel? _label;

    public WorkbookBuilder(SqlRunner sql, string itemTypeId, SensitivityLabel? label)
    {
        _sql = sql;
        _itemTypeId = itemTypeId;
        _label = label;
    }

    public void Build(string path)
    {
        using (var workbook = new XLWorkbook())
        {
            foreach (var sheet in SheetFactory.CreateAll(_sql, _itemTypeId))
            {
                Console.WriteLine($"  {sheet.Name}");
                var writer = new SheetWriter(workbook.AddWorksheet(sheet.Name));
                sheet.Write(writer);
                writer.Finish();
            }

            workbook.SaveAs(path);
        }

        if (_label is not null)
        {
            AddSensitivityLabel(path, _label);
        }
    }

    /// <summary>
    /// Writes the label as the part docMetadata/LabelInfo.xml, as current Office versions write
    /// it. A label that encrypts the file cannot be set this way.
    /// </summary>
    private static void AddSensitivityLabel(string path, SensitivityLabel label)
    {
        using var document = SpreadsheetDocument.Open(path, isEditable: true);
        var part = document.AddLabelInfoPart();
        part.ClassificationLabelList = new ClassificationLabelList(new ClassificationLabel
        {
            Id = FormatId(label.LabelId),
            Enabled = true,
            Method = "Standard",
            SiteId = FormatId(label.SiteId),
            Removed = false,
        });
    }

    /// <summary>Office writes the ids upper case, in braces.</summary>
    private static string FormatId(Guid id) => id.ToString("B").ToUpperInvariant();
}
