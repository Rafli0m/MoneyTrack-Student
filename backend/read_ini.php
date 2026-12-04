<?php
$iniPath = 'C:\xampp\php\php.ini';
if (!file_exists($iniPath)) {
    echo "php.ini does not exist!\n";
    exit(1);
}

$lines = file($iniPath);
$found = false;
foreach ($lines as $num => $line) {
    if (stripos($line, 'upload_tmp_dir') !== false || stripos($line, 'sys_temp_dir') !== false) {
        echo ($num + 1) . ": " . trim($line) . "\n";
        $found = true;
    }
}

if (!$found) {
    echo "upload_tmp_dir not found in php.ini\n";
}
