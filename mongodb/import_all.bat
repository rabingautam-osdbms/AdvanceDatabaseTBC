@echo off
rem Khaja Express - import all six CSV files (Windows).
rem Open Command Prompt in the mongodb folder and type:   import_all.bat
rem --drop empties each collection first, so you can run this again safely.
for %%c in (customers restaurants dishes riders orders reviews) do (
  echo Importing %%c ...
  mongoimport --db khaja_express --collection %%c --type csv --headerline --ignoreBlanks --drop --file data\%%c.csv
)
mongosh --quiet --file fix_types.js
pause
