$rootPath =
$logPath =
$certPathPriv =
$certPathRoot =
$writeLogsBool = $true
$PfxPasswordVpn =

function FileExists{
    param([string]$file)    
    return Test-Path $file
}
function IsCertInstalled{
    param(                                                       [string] $path,
          [System.Security.Cryptography.X509Certificates.X509Certificate2]$cert)
    $certThumb = $cert.Thumbprint
    return Test-Path $path$certThumb
}
function OlderThanNow{
    param([System.Security.Cryptography.X509Certificates.X509Certificate2]$cert)
    $certExpiry = $cert.NotAfter
    $now = Get-Date
    return ($certExpiry -gt $now)
}
function Write-Log {
    param(
        [Parameter(Mandatory = $true)]
        [string]$Message,
 
        [ValidateSet("INFO", "WARN", "ERROR")]
        [string]$Level = "INFO"
    )
    
    if (!(Test-Path $logPath$Env:UserName)){
        New-Item -Path $logPath$Env:UserName -ItemType Directory
    }

    $userLogPath = "$logPath$Env:UserName\"
    $logFileName = Get-Date -Format "dd-MM-yyyy"

    if (!(Test-Path "$userLogPath$($logFileName).txt")){
        New-Item -Path "$userLogPath$($logFileName).txt"
    }

    $LogFile = "$userLogPath$($logFileName).txt"
    
    if ($writeLogsBool){
        $Timestamp = Get-Date -Format "yyyy-MM-dd HH:mm:ss:fff"
        $Line = "$Timestamp [$Level] $Message"
        Add-Content -Path $LogFile -Value $Line -Encoding UTF8
    }
}
function InstallInPersonalCert{
    param($cert)
    $ErrLine = "Line: "+$MyInvocation.ScriptLineNumber+", Called: "+$MyInvocation.InvocationName
    try {
        if ($cert -is [System.Security.Cryptography.X509Certificates.X509Certificate2]){
            $store = New-Object System.Security.Cryptography.X509Certificates.X509Store("My", "CurrentUser")
            $store.Open([System.Security.Cryptography.X509Certificates.OpenFlags]::MaxAllowed)
            $store.Add($cert)
            $store.Close()
            if (IsCertInstalled $certPathPriv $cert){
                Write-Log ("Successfully installed '"+$cert.Thumbprint+"' ("+$cert.Subject+" Expires "+($cert.NotAfter | Get-Date -format "dd/MM/yyyy")+") in "+$certPathPriv)
            }
            else{
                Write-Log ("'"+$cert.Thumbprint+"' ("+$cert.Subject+", Expires: "+($cert.NotAfter | Get-Date -format "dd/MM/yyyy")+") was not installed succesfully in '"+$certPathPriv+"'")
                return $false
            }
            return $true
        }
        else{
            throw "Wrong param type/Cannot cast into [System.Security.Cryptography.X509Certificates.X509Certificate2]"
        }
    }
    catch {
        if ($cert -isnot [System.Security.Cryptography.X509Certificates.X509Certificate2]){
            Write-Log ("Failed to install '"+$cert+"' in '"+$certPathPriv+" ($_) ("+$ErrLine+")") "Error"
        }
        else{
            Write-Log ("Failed to Install '"+$cert.Thumbprint+"' in '"+$certPathPriv+"' ($_) ("+$ErrLine+")") "Error"
        }
        return $false
    }
    return $null
}
function InstallInRootCACert{
    param($cert)
    $ErrLine = "Line: "+$MyInvocation.ScriptLineNumber+", Called: "+$MyInvocation.InvocationName
    try {
        if ($cert -is [System.Security.Cryptography.X509Certificates.X509Certificate2]){
            $store = New-Object System.Security.Cryptography.X509Certificates.X509Store("Root", "CurrentUser")
            $store.Open([System.Security.Cryptography.X509Certificates.OpenFlags]::MaxAllowed)
            $store.Add($cert)
            $store.Close()
            if (IsCertInstalled $certPathRoot $cert){
                Write-Log ("Successfully installed '"+$cert.Thumbprint+"' ("+$cert.Subject+" Expires "+($cert.NotAfter | Get-Date -format "dd/MM/yyyy")+") in "+$certPathRoot)
            }
            else{
                Write-Log ("'"+$cert.Thumbprint+"' ("+$cert.Subject+", Expires: "+($cert.NotAfter | Get-Date -format "dd/MM/yyyy")+") was not installed succesfully in '"+$certPathRoot+"'")
                return $false
            }
            return $true
        }
        else{
            throw "Wrong param type/Cannot cast into [System.Security.Cryptography.X509Certificates.X509Certificate2]"
        }
    }
    catch {
        if ($cert -isnot [System.Security.Cryptography.X509Certificates.X509Certificate2]){
            Write-Log ("Failed to install '"+$cert+"' in '"+$certPathRoot+"' ($_) ("+$ErrLine+")") "Error"
        }
        else{
            Write-Log ("Failed to Install '"+$cert.Thumbprint+"' in '"+$certPathRoot+"' ($_) ("+$ErrLine+")") "Error"
        }
        return $false
    }
    return $null
}
function UninstallCertPriv{
    param($cert)
    $ErrLine = "Line: "+$MyInvocation.ScriptLineNumber+", Called: "+$MyInvocation.InvocationName
    try{
        if ($cert -is [System.Security.Cryptography.X509Certificates.X509Certificate2]){
            $certThumb = $cert.Thumbprint
            Remove-Item $certPathPriv$certThumb -ErrorAction Stop
            if(!(IsCertInstalled $certPathPriv $cert)){
                Write-Log ("Successfully uninstalled '"+$cert.Thumbprint+"' ("+$cert.Subject+", Expires: "+($cert.NotAfter | Get-Date -format "dd/MM/yyyy")+") from '"+$certPathPriv+"'")
            }
            else{
                Write-Log ("'"+$cert.Thumbprint+"' ("+$cert.Subject+", Expires: "+($cert.NotAfter | Get-Date -format "dd/MM/yyyy")+") was not uninstalled succecsfully from '"+$certPathPriv+"'")
                return $false
            }
            return $true
        }
        else{
            throw "Wrong param type/Cannot cast into [System.Security.Cryptography.X509Certificates.X509Certificate2]"
        }
    }
    catch{
        if($cert -isnot [System.Security.Cryptography.X509Certificates.X509Certificate2]){
            Write-Log ("Failed to uninstall '"+$cert+"' from '"+$certPathPriv+"' ($_) ("+$ErrLine+")") "Error"
        }
        else{
            Write-Log ("Failed to uninstall '"+$cert.Thumprint+"' in '"+$certPathPriv+"' ($_) ("+$ErrLine+")") "Error"
        }
        return $false
    }
    return $null
}
function UninstallCertRoot{
    param($cert)
    $ErrLine = "Line: "+$MyInvocation.ScriptLineNumber+", Called: "+$MyInvocation.InvocationName
    try{
        if ($cert -is [System.Security.Cryptography.X509Certificates.X509Certificate2]){
            $certThumb = $cert.Thumbprint
            Remove-Item $certPathRoot$certThumb -ErrorAction Stop
            if(!(IsCertInstalled $certPathRoot $cert)){
                Write-Log ("Successfully uninstalled '"+$cert.Thumbprint+"' ("+$cert.Subject+", Expires: "+($cert.NotAfter | Get-Date -format "dd/MM/yyyy")+") from '"+$certPathRoot+"'")
            }
            else{
                Write-Log ("'"+$cert.Thumbprint+"' ("+$cert.Subject+", Expires: "+($cert.NotAfter | Get-Date -format "dd/MM/yyyy")+") was not uninstalled succecsfully from '"+$certPathRoot+"'")
                return $false
            }
            return $true
        }
        else{
            throw "Wrong param type/Cannot cast into [System.Security.Cryptography.X509Certificates.X509Certificate2]"
        }
    }
    catch{
        if($cert -isnot [System.Security.Cryptography.X509Certificates.X509Certificate2]){
            Write-Log ("Failed to uninstall '"+$cert+"' from '"+$certPathRoot+"' ($_) ("+$ErrLine+")") "Error"
        }
        else{
            Write-Log ("Failed to uninstall '"+$cert.Thumprint+"' in '"+$certPathRoot+"' ($_) ("+$ErrLine+")") "Error"
        }
        return $false
    }
    return $null
}
function GetAllCertsToInstall{
    param([string] $path = $rootPath)
    $certsList = @()
    foreach($doc in (Get-ChildItem -Path $path | where { $_.name -like "*.crt" -or $_.name -like "*.p12"})){
        $cert = New-Object System.Security.Cryptography.X509Certificates.X509Certificate2($doc, $PfxPasswordVpn, [System.Security.Cryptography.X509Certificates.X509KeyStorageFlags]"PersistKeySet")
        $certsList += $cert
    }
    foreach ($cert in $certsList){
        Write-Log ("Found '"+$cert.Thumbprint+"' ("+$cert.Subject+", Expires "+($cert.NotAfter | Get-Date -Format "dd/MM/yyyy")+") in '"+$path+"'")
    }

    $finalCertsList = $certsList | Group-Object -Property Subject | ForEach-Object {$_.Group | Sort-Object NotAfter -Descending | Select-Object -First 1} 

    foreach ($cert in $finalCertsList){
        Write-Log ("Returning '"+$cert.Thumbprint+"' ("+$cert.Subject+", Expires "+($cert.NotAfter | Get-Date -Format "dd/MM/yyyy")+")")
    }
    return $finalCertsList
}

Write-Log "--------Start--------"

$certsToInstall = GetAllCertsToInstall
try{

    $errLine = "Line: "+$MyInvocation.Line+", Called: "+$MyInvocation.InvocationName
    foreach ($cert in $certsToInstall){
        if(!$cert.HasPrivateKey){
            if (IsCertInstalled $certPathRoot $cert){
                Write-Log ("'"+$cert.Thumbprint+"' is already installed")
                continue
            }
            else{
                $oldExpiredExists = $false
                $oldValidExists = $false
                $noneExists = $true
                foreach ($installedCert in (Get-ChildItem -Path $certPathRoot)){
                    if ( ($installedCert.Subject -eq $cert.Subject) -and !(OlderThanNow $installedCert) ){
                        $oldExpiredExists = $true
                        $noneExists = $false
                    }
                    if ( ($installedCert.Subject -eq $cert.Subject) -and (OlderThanNow $installedCert) ){
                        $oldValidExists = $true
                        $noneExists = $false
                    }
                }
                if($oldExpiredExists){
                    InstallInRootCACert $cert
                    UninstallCertRoot $installedCert
                }
                else-if($oldValidExists){
                    Write-Log ("Didn't install '"+$cert+"'. Already existing one is still valid")
                    continue
                }
                else-if($noneExists){
                    InstallInRootCACert $cert
                }
            }       
        }
        else{
            if (IsCertInstalled $certPathPriv $cert){
                Write-Log ("'"+$cert.Thumbprint+"' is already installed")
                continue
            }
            else{
                $oldExpired = $null
                $oldValidExists = $false
                $noneExists = $true
                foreach ($installedCert in (Get-ChildItem -Path $certPathPriv)){
                    if ( ($installedCert.Subject -eq $cert.Subject) -and !(OlderThanNow $installedCert) ){
                        $oldExpired = $installedCert
                        $noneExists = $false
                    }
                    if ( ($installedCert.Subject -eq $cert.Subject) -and (OlderThanNow $installedCert) ){
                        $oldValidExists = $true
                        $noneExists = $false
                    }
                }
                if($oldExpired -ne $null){
                    InstallInPersonalCert $cert
                    UninstallCertPriv $oldExpired
                }
                if($oldValidExists){
                    Write-Log ("Didn't install '"+$cert+"'. Already existing one is still valid")
                    continue
                }
                if($noneExists){
                    InstallInPersonalCert $cert
                }
            }
        }
    }
}
catch{
    Write-Log ($_+" "+$errLine)
}
















<# 1. Start the background auto-clicker loop BEFORE running the import
$clickerJob = Start-Job -ScriptBlock {
    Add-Type -TypeDefinition @"
    using System;
    using System.Runtime.InteropServices;
    public class Win32 {
        [DllImport("user32.dll")] public static extern IntPtr FindWindow(string lpClass, string lpWindow);
        [DllImport("user32.dll")] public static extern IntPtr FindWindowEx(IntPtr hKey, IntPtr hChild, string lpClass, string lpWindow);
        [DllImport("user32.dll")] public static extern IntPtr SendMessage(IntPtr hWnd, uint Msg, IntPtr wParam, IntPtr lParam);
    }
"@
    # Keep scanning for the warning window for up to 5 seconds
    for ($i = 0; $i -lt 50; $i++) {
        $hwnd = [Win32]::FindWindow("#32770", "Security Warning")
        if ($hwnd -ne [IntPtr]::Zero) {
            $btn = [Win32]::FindWindowEx($hwnd, [IntPtr]::Zero, "Button", "&Yes")
            if ($btn -ne [IntPtr]::Zero) {
                [Win32]::SendMessage($hwnd, 0x0111, [IntPtr]6, $btn) # Force click "Yes"
                break
            }
        }
        Start-Sleep -Milliseconds 100
    }
}
2. Now your IF block can safely run the freezing command
if (Test-Path $rootPath"cert_GP_SelfSigned_Cert_CA 1.crt") {
    # The moment this line freezes, the background job clicks the popup instantly
    Import-Certificate -FilePath $newCert -CertStoreLocation "Cert:\CurrentUser\Root"
}#>


# 3. Clean up the background worker
#Remove-Job -Job $clickerJob -Force
Write-Log "---------End---------`n"