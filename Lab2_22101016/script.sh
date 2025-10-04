#!/bin/bash

# Define the expected output file name
OUTPUT_FILE="22101016.txt"

# Step 1: Run yacc to generate parser files
yacc -d -y --debug --verbose 22101016.y
if [ $? -ne 0 ]; then
    echo "Error: yacc failed to generate parser files"
    exit 1
fi
echo "Generated the parser C file and header file"

# Step 2: Compile the parser object file
g++ -w -c -o y.o y.tab.c
if [ $? -ne 0 ]; then
    echo "Error: Failed to generate parser object file"
    exit 1
fi
echo "Generated the parser object file"

# Step 3: Run flex to generate scanner file
flex 22101016.l
if [ $? -ne 0 ]; then
    echo "Error: flex failed to generate scanner file"
    exit 1
fi
echo "Generated the scanner C file"

# Step 4: Compile the scanner object file
g++ -fpermissive -w -c -o l.o lex.yy.c
if [ $? -ne 0 ]; then
    echo "Error: Failed to generate scanner object file"
    exit 1
fi
echo "Generated the scanner object file"

# Step 5: Link the object files to create the executable
g++ y.o l.o -o parser
if [ $? -ne 0 ]; then
    echo "Error: Failed to link object files"
    exit 1
fi
echo "Generated the executable (parser)"

# Step 6: Check if input file exists
if [ ! -f "input1.c" ]; then
    echo "Error: Input file input1.c not found"
    exit 1
fi

# Step 7: Run the parser with input1.c
./parser input1.c
if [ $? -ne 0 ]; then
    echo "Error: Parser execution failed"
    exit 1
fi
echo "Parser executed successfully"

# Step 8: Check and display the output file
if [ -f "$OUTPUT_FILE" ]; then
    echo "Displaying $OUTPUT_FILE"
    cat "$OUTPUT_FILE"
else
    echo "Error: Output file $OUTPUT_FILE not found"
    exit 1
fi