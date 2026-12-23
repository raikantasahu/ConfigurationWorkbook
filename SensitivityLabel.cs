using System.Text.RegularExpressions;

namespace ConfigWorkbook;

/// <summary>
/// The Microsoft Purview sensitivity label that the program puts in the workbook, so Office does
/// not ask for a label before editing. The values come from data\SensitivityLabel.psd1.
/// </summary>
internal sealed partial record SensitivityLabel(Guid LabelId, Guid SiteId)
{
    /// <summary>The label file, in the "data" folder next to the program.</summary>
    public static string DefaultPath { get; } =
        Path.Combine(AppContext.BaseDirectory, "data", "SensitivityLabel.psd1");

    /// <summary>
    /// Reads the label from a .psd1 file with LabelId and SiteId. Returns null when the file does
    /// not exist. Throws <see cref="InvalidDataException"/> when a value is missing, is not a
    /// GUID, or is all zeros.
    /// </summary>
    public static SensitivityLabel? Load(string path)
    {
        if (!File.Exists(path))
        {
            return null;
        }

        // A PowerShell data file keys its values case-insensitively.
        var values = new Dictionary<string, string>(StringComparer.OrdinalIgnoreCase);
        foreach (var line in File.ReadLines(path))
        {
            var match = GetAssignmentRegex().Match(line);
            if (match.Success)
            {
                values[match.Groups["key"].Value] = match.Groups["value"].Value;
            }
        }

        return new SensitivityLabel(
            ParseId(values, "LabelId", path),
            ParseId(values, "SiteId", path));
    }

    private static Guid ParseId(Dictionary<string, string> values, string key, string path)
    {
        if (values.TryGetValue(key, out var text) && Guid.TryParse(text, out var id) && id != Guid.Empty)
        {
            return id;
        }

        throw new InvalidDataException($"The sensitivity label file '{path}' has no valid {key}.");
    }

    /// <summary>A line such as  LabelId = '00000000-...'  in a .psd1 file.</summary>
    [GeneratedRegex("""^\s*(?<key>\w+)\s*=\s*(['"])(?<value>[^'"]*)\1""")]
    private static partial Regex GetAssignmentRegex();
}
