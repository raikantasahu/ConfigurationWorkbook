# The sensitivity label that ConfigWorkbook puts in each workbook it writes,
# so Office does not ask for a label before editing. Copy this file to
# SensitivityLabel.psd1 in the same folder, and set the values there. Git
# ignores SensitivityLabel.psd1. Without it, the workbooks get no label.
#
# Get the values from a file that Office labeled, e.g. "General", in the
# same environment. Its docMetadata\LabelInfo.xml part has them:
#
#     <clbl:label id="{LabelId}" ... siteId="{SiteId}" ... />
#
# Use only a label that does not encrypt the file.
@{
    # The id of the label.
    LabelId = '00000000-0000-0000-0000-000000000000'

    # The id of the organization (the tenant).
    SiteId  = '00000000-0000-0000-0000-000000000000'
}
