#!/bin/sh
# Khaja Express · import all six CSV files (Mac and Linux).
# Open Terminal in the mongodb folder and type:   sh import_all.sh
# --drop empties each collection first, so you can run this again safely.
for c in customers restaurants dishes riders orders reviews
do
  echo "Importing $c ..."
  mongoimport --db khaja_express --collection $c --type csv --headerline --ignoreBlanks --drop --file data/$c.csv
done
mongosh --quiet --file fix_types.js
