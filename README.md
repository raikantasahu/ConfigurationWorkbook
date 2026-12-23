# ConfigWorkbook

ConfigWorkbook writes the configuration workbook of one Aras Innovator ItemType to an Excel file.
The program logs in to an Innovator server, runs SQL queries through ApplySQL, and writes the
results to 12 worksheets.

## Requirements

- The .NET 10 SDK.
- An Aras Innovator server. The program uses the IOM (Aras.IOM 15.1.2).
- A user that can run ApplySQL. By default, only members of Administrators can run ApplySQL.

## Build

```bash
dotnet build ConfigWorkbook.csproj
```

## Run

```bash
dotnet run --project ConfigWorkbook.csproj -- --url http://<server>/<web-alias> --database <db> --user <name> --itemtype Part
```

| Option | Required | Description |
|---|---|---|
| `-u`, `--url <url>` | Yes | The Innovator server URL. |
| `-d`, `--database <name>` | Yes | The database name. |
| `-n`, `--user <name>` | Yes | The Innovator login name. |
| `-t`, `--itemtype <name>` | Yes | The name of the ItemType, for example `Part`. |
| `-p`, `--password <pw>` | No | The password, or its MD5. If you do not give it, the program asks for it. |
| `-o`, `--output <file>` | No | The workbook to write. The default is `<itemtype> Configuration Workbook.xlsx`. The name must end in `.xlsx`. |
| `-h`, `--help` | No | Show the help. |

### Exit codes

| Code | Meaning |
|---|---|
| 0 | The program wrote the workbook. |
| 1 | A query failed, or the program could not write the workbook. |
| 2 | Bad usage, the sensitivity label file is not valid, the login failed, or the ItemType does not exist. |

### Sensitivity label

The program can put a Microsoft Purview sensitivity label in the workbook, so Office does not ask
for a label before editing.

1. Copy `data/SensitivityLabel.example.psd1` to `data/SensitivityLabel.psd1`.
2. In `data/SensitivityLabel.psd1`, set `LabelId` and `SiteId`. The example file tells where to get them.
3. Build the program. The build copies the file to the `data` folder next to the program.

If `data/SensitivityLabel.psd1` is not next to the program, the workbook gets no label.
Git ignores `data/SensitivityLabel.psd1`. Use only a label that does not encrypt the file.

> **Note:** If you delete `data/SensitivityLabel.psd1`, also delete the copy in `bin/.../data`.
> The build does not remove it.

### run.bat

`run-template.bat` is a wrapper for the program. It keeps the connection settings in one place.

1. Copy `run-template.bat` to `run.bat`.
2. In `run.bat`, set `INNOVATOR_URL`, `INNOVATOR_DB` and `INNOVATOR_USER`.
3. Set `INNOVATOR_PASSWORD` too, or leave it empty to get a password prompt.
4. Run `run.bat <itemtype> [extra options]`, for example `run.bat Part`.

Git ignores `run.bat`, so your settings and credentials stay out of the repository.
You can also set the `INNOVATOR_*` variables in the environment. They override the values in the file.

### Many workbooks

`New-ConfigurationWorkbooks.ps1` writes the workbooks of a list of ItemTypes in one run.

1. Copy `data/InnovatorConnection.example.psd1` to `data/InnovatorConnection.psd1`, and set the login details.
   The file has the format of `InnovatorConnection.psd1` in RSA.Scripts. To use that file, give `-ConnectionFile`.
2. Copy `data/Workbooks.example.psd1` to `data/Workbooks.psd1`. List an `ItemTypeName` and an `OutputDirectory` for each workbook.
3. Run the script:

```powershell
.\New-ConfigurationWorkbooks.ps1
```

```powershell
.\New-ConfigurationWorkbooks.ps1 -ConfigFile C:\Lists\CAD.psd1 -ConnectionFile ..\RSA.Scripts\DataTransformation\scripts\InnovatorConnection.psd1
```

Each workbook is `<ItemTypeName> Configuration Workbook.xlsx` in its `OutputDirectory`. A relative
`OutputDirectory` is relative to the folder of the list file, not to the current folder. For example, in
`data/Workbooks.psd1`, `..\Workbooks\Part` gives `Workbooks\Part` in the project folder. If the connection
file has no password, the script asks for it one time. The script sends the password to the program on
standard input, so it is not on the command line. When one ItemType fails, the script continues with the
next one. At the end, it shows the result of each ItemType. The exit code is 0 when all workbooks were
written, 1 when one or more failed, and 2 when a settings file is missing or not valid.

Git ignores `data/InnovatorConnection.psd1` and `data/Workbooks.psd1`.

## The workbook

| Sheet | Contents |
|---|---|
| Packaging | The package that contains the ItemType. |
| Properties | The properties of the ItemType. |
| Relationship Types | The RelationshipTypes. Each null RelationshipType also gets the properties of its relationship ItemType. A RelationshipType with a Tree Grid View tab also gets the names of the Tree Grid View and its Query Definition. |
| Views | The views. Each form gets its fields, field events and form events. |
| Server Events | The server events. |
| Actions | The actions. |
| Life Cycle Maps | The life cycle maps. Each map gets its states. |
| Permissions | The permissions, grouped by permission. |
| Can Add | The identities that can add the ItemType. |
| Client Events | The client events. |
| Reports | The reports. |
| Client Style (CUI) | The presentation configurations, command bar sections and command bar items. |

For screenshots of the 12 sheets for the `Part` ItemType, see [docs/screenshots](docs/screenshots/README.md).

> **Note:** The program does not make screenshots. Make the screenshots of the Forms and the Life Cycle
> Maps manually, and add them to the workbook.

## Project structure

| Path | Contents |
|---|---|
| `New-ConfigurationWorkbooks.ps1` | Runs the program for each ItemType in `data/Workbooks.psd1`. |
| `data/*.example.psd1` | Examples of the local settings files: the sensitivity label, the login details and the workbook list. |
| `Program.cs` | The entry point: it reads the options, logs in, finds the ItemType and builds the workbook. |
| `Options.cs` | The command-line options and the help text. |
| `SqlRunner.cs` | Runs a query from `Sql/` through ApplySQL and reads the rows. |
| `SheetWriter.cs` | Writes titles and tables to a worksheet. |
| `WorkbookBuilder.cs` | Writes each sheet that `SheetFactory` makes, saves the workbook, and adds the sensitivity label. |
| `SensitivityLabel.cs` | Reads the sensitivity label from `data/SensitivityLabel.psd1`. |
| `Sheets/Sheet.cs` | The `Sheet` base class and the `Column` record. |
| `Sheets/SheetFactory.cs` | Makes the sheets in workbook order. |
| `Sheets/*Sheet.cs` | One class for each sheet, with its columns and its code. |
| `Sql/*.sql` | The queries. The build puts them into the program as resources. |

### Add a sheet

1. Add a query to `Sql/`, for example `Sql/MyQuery.sql`.
2. Add a class to `Sheets/` that derives from `Sheet`. Give it a `Name`, its columns, and a `Write` method.
3. Add the class to the list in `SheetFactory.CreateAll`, at the position of the sheet in the workbook.

### Write a query

- Use a snake_case alias for each column. The `Column` keys use these aliases.
- Use `@ItemTypeId`, `@SourceId`, `@FormId` or `@MapId` for an id. ApplySQL has no bind parameters, so
  the program checks that each id has 32 hex characters, then puts it into the SQL text.
- Put comments only on lines that start with `--`. The program removes these lines, because ApplySQL
  joins the lines of a query and a line comment would hide the rest of the SQL.
- A NULL column is missing from the ApplySQL response, so the program reads it as an empty value.

## License

This project is published under the MIT License. See [LICENSE](LICENSE).
