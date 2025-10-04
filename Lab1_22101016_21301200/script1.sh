#!/bin/bash

yacc -d -y --debug --verbose 22101016_21301200.y
echo 'Generated the parser C file as well the header file'
g++ -w -c -o y.o y.tab.c
echo 'Generated the parser object file'
flex 22101016_21301200.l
echo 'Generated the scanner C file'
g++ -fpermissive -w -c -o l.o lex.yy.c
echo 'Generated the scanner object file'
g++ y.o l.o -o 22101016_21301200
echo 'All ready, running'
./22101016_21301200 input2.txt