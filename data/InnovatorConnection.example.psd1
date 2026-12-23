# The login details for New-ConfigurationWorkbooks.ps1, in the format of
# InnovatorConnection.psd1 of RSA.Scripts. Copy this file to
# InnovatorConnection.psd1 in the same folder, and set the values there. Git
# ignores InnovatorConnection.psd1, so its values stay on this computer.
@{
    Url      = 'http://host/r39'
    Database = 'MyDatabase'

    # ApplySQL needs an administrator by default.
    User     = 'admin'

    # The password, as plain text or as its Innovator MD5. Leave it empty to
    # be asked for the password one time, at the start.
    Password = ''
}
