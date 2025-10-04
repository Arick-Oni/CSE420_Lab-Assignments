%{

#include "symbol_table.h"
#include <cstring>

#define YYSTYPE symbol_info*

extern FILE *yyin;
int yyparse(void);
int yylex(void);
extern YYSTYPE yylval;

// symbol table here.
symbol_table *table;

// global variables 
string current_type;
string current_func_name;
string current_func_return_type;
vector<pair<string, string> > current_func_params;
vector<pair<string, int> > param_errors;
//helper functions
bool is_function_definition = false;
bool error_found = false;
int error_count = 0;

int lines = 1;
ofstream outlog;
ofstream outerr;

void yyerror(const char *s)
{
    outlog << "Error at line " << lines << ": " << s << endl << endl;
    outerr << "At line no: " << lines << " " << s << endl << endl;
    error_found = true;
    error_count++;
}

// check for function declaration 
bool is_function_declared(string name) {
    symbol_info* temp = new symbol_info(name, "ID");
    symbol_info* found = table->lookup(temp);
    delete temp;
    return found != NULL && found->get_is_function();
}

// check for variable in current scope
bool is_variable_declared_current_scope(string name) {
    symbol_info* temp = new symbol_info(name, "ID");
    symbol_info* found = table->lookup_current_scope(temp);
    delete temp;
    return found != NULL;
}

%}

%token IF ELSE FOR WHILE DO BREAK INT CHAR FLOAT DOUBLE VOID RETURN SWITCH CASE DEFAULT CONTINUE PRINTLN ADDOP MULOP INCOP DECOP RELOP ASSIGNOP LOGICOP NOT LPAREN RPAREN LCURL RCURL LTHIRD RTHIRD COMMA SEMICOLON CONST_INT CONST_FLOAT ID

%nonassoc LOWER_THAN_ELSE
%nonassoc ELSE

%%

start : program
	{
		outlog << "At line no: " << lines << " start : program " << endl << endl;
		outlog << "Symbol Table" << endl << endl;
		table->print_all_scopes(outlog);
	}
	;

program : program unit
	{
		outlog << "At line no: " << lines << " program : program unit " << endl << endl;
		outlog << $1->get_name() + "\n" + $2->get_name() << endl << endl;
		$$ = new symbol_info($1->get_name() + "\n" + $2->get_name(), "program");
	}
	| unit
	{
		outlog << "At line no: " << lines << " program : unit " << endl << endl;
		outlog << $1->get_name() << endl << endl;
		$$ = new symbol_info($1->get_name(), "program");
	}
	;

unit : var_declaration
	 {
		outlog << "At line no: " << lines << " unit : var_declaration " << endl << endl;
		outlog << $1->get_name() << endl << endl;
		$$ = new symbol_info($1->get_name(), "unit");
	 }
     | func_definition
     {
		outlog << "At line no: " << lines << " unit : func_definition " << endl << endl;
		outlog << $1->get_name() << endl << endl;
		$$ = new symbol_info($1->get_name(), "unit");
	 }
     ;

func_definition : type_specifier ID LPAREN parameter_list RPAREN {
			// Create and insert function symbol before compound statement
			current_func_name = $2->get_name();
            current_func_return_type = $1->get_name();
			symbol_info* temp = new symbol_info($2->get_name(), "ID");
            symbol_info* found = table->lookup(temp);
            delete temp;

			for (const auto& error : param_errors) {
                outerr << "At line no: " << error.second << " Multiple declaration of variable " << error.first << " in parameter of " << $2->get_name() << endl << endl;
                outlog << "At line no: " << error.second << " Multiple declaration of variable " << error.first << " in parameter of " << $2->get_name() << endl << endl;
				error_found = true;
                error_count++;
            }
            param_errors.clear();
			if (found != NULL) {
                // Symbol already exists
                if (found->get_is_function()) {
                    // Multiple function declaration
                    outerr << "At line no: " << lines << " Multiple declaration of function " << $2->get_name() << endl << endl;
					outlog << "At line no: " << lines << " Multiple declaration of function " << $2->get_name() << endl << endl;
                    error_found = true;
                    error_count++;
                } else {
                    // Conflict with a non-function symbol (e.g., variable or array)
                    outerr << "At line no: " << lines << " Multiple declaration of function " << $2->get_name() << endl << endl;
					outlog << "At line no: " << lines << " Multiple declaration of function " << $2->get_name() << endl << endl;
                    error_found = true;
                    error_count++;
                }
            } else {
                // No conflict, insert the function
                vector<pair<string, string> > params = current_func_params;
                symbol_info* func = new symbol_info($2->get_name(), "ID", $1->get_name());
                func->set_as_function($1->get_name(), params);
                table->insert(func);
            }

		} compound_statement
		{	
			outlog << "At line no: " << lines << " func_definition : type_specifier ID LPAREN parameter_list RPAREN compound_statement " << endl << endl;
			outlog << $1->get_name() << " " << $2->get_name() << "(" + $4->get_name() + ")\n" << $7->get_name() << endl << endl;
			
			$$ = new symbol_info($1->get_name() + " " + $2->get_name() + "(" + $4->get_name() + ")\n" + $7->get_name(), "func_def");	
			
			// Clear function parameters for next function
			current_func_params.clear();

		}
		| type_specifier ID LPAREN RPAREN {
			// Create and insert function symbol before compound statement
			current_func_name = $2->get_name();
            current_func_return_type = $1->get_name();
			if(!is_function_declared($2->get_name())) {
				vector<pair<string, string> > params;
				symbol_info* func = new symbol_info($2->get_name(), "ID", $1->get_name());
				func->set_as_function($1->get_name(), params);
				table->insert(func);
			}
			
		} compound_statement
		{
			outlog << "At line no: " << lines << " func_definition : type_specifier ID LPAREN RPAREN compound_statement " << endl << endl;
			outlog << $1->get_name() << " " << $2->get_name() << "()\n" << $6->get_name() << endl << endl;
			
			$$ = new symbol_info($1->get_name() + " " + $2->get_name() + "()\n" + $6->get_name(), "func_def");	
		}
		;

parameter_list : parameter_list COMMA type_specifier ID
		{
			outlog << "At line no: " << lines << " parameter_list : parameter_list COMMA type_specifier ID " << endl << endl;
			outlog << $1->get_name() << "," << $3->get_name() << " " << $4->get_name() << endl << endl;
					
			$$ = new symbol_info($1->get_name() + "," + $3->get_name() + " " + $4->get_name(), "param_list");
			
			// Store parameter info
			pair<string, string> param($3->get_name(), $4->get_name());
			for (auto& p : current_func_params) {
                if (p.second == $4->get_name()) {
                    param_errors.push_back({$4->get_name(), lines});
                }
            }
			current_func_params.push_back(param);
		}
		| parameter_list COMMA type_specifier
		{
			outlog << "At line no: " << lines << " parameter_list : parameter_list COMMA type_specifier " << endl << endl;
			outlog << $1->get_name() << "," << $3->get_name() << endl << endl;
			
			$$ = new symbol_info($1->get_name() + "," + $3->get_name(), "param_list");
			
			pair<string, string> param($3->get_name(), "");
			current_func_params.push_back(param);
		}
 		| type_specifier ID
 		{
			outlog << "At line no: " << lines << " parameter_list : type_specifier ID " << endl << endl;
			outlog << $1->get_name() << " " << $2->get_name() << endl << endl;
			
			$$ = new symbol_info($1->get_name() + " " + $2->get_name(), "param_list");
			
			//storing  the necessary information about the function parameters
			// They will be needed when you want to enter the function into the symbol table

			pair<string, string> param($1->get_name(), $2->get_name());
			current_func_params.push_back(param);
		}
		| type_specifier
		{
			outlog << "At line no: " << lines << " parameter_list : type_specifier " << endl << endl;
			outlog << $1->get_name() << endl << endl;
			
			$$ = new symbol_info($1->get_name(), "param_list");
			
			// Store parameter info without name
			pair<string, string> param($1->get_name(), "");
			current_func_params.push_back(param);
		}
 		;

compound_statement : LCURL {
		// Enter a new scope
		table->enter_scope();
		
		// If we're in a function definition, add parameters to current scope
		if(!current_func_params.empty()) {
			for(auto param : current_func_params) {
				if(!param.second.empty()) {
					symbol_info* param_symbol = new symbol_info(param.second, "ID", param.first);
					table->insert(param_symbol);
				}
			}
		}
	} statements RCURL
	{ 
		outlog << "At line no: " << lines << " compound_statement : LCURL statements RCURL " << endl << endl;
		outlog << "{\n" + $3->get_name() + "\n}" << endl << endl;
		
		// Exit the current scope
		table->exit_scope();
		
		$$ = new symbol_info("{\n" + $3->get_name() + "\n}", "comp_stmnt");
	}
	| LCURL {
		// Enter a new scope
		table->enter_scope();
	} RCURL
	{ 
		outlog << "At line no: " << lines << " compound_statement : LCURL RCURL " << endl << endl;
		outlog << "{\n}" << endl << endl;
		
		// Exit the current scope
		table->exit_scope();
		
		$$ = new symbol_info("{\n}", "comp_stmnt");
	}
	;
 		    
var_declaration : type_specifier declaration_list SEMICOLON
		 {
			outlog << "At line no: " << lines << " var_declaration : type_specifier declaration_list SEMICOLON " << endl << endl;
			outlog << $1->get_name() << " " << $2->get_name() << ";" << endl << endl;
			
			$$ = new symbol_info($1->get_name() + " " + $2->get_name() + ";", "var_dec");
			
			// Store the current type for use in declaration_list
			current_type = $1->get_name();
			
			
			if(current_type == "void") {
				yyerror("variable type cannot be void");
			}
		 }
 		 ;

type_specifier : INT
		{
			outlog << "At line no: " << lines << " type_specifier : INT " << endl << endl;
			outlog << "int" << endl << endl;
			
			$$ = new symbol_info("int", "type");
			current_type = "int";
	    }
 		| FLOAT
 		{
			outlog << "At line no: " << lines << " type_specifier : FLOAT " << endl << endl;
			outlog << "float" << endl << endl;
			
			$$ = new symbol_info("float", "type");
			current_type = "float";
	    }
 		| VOID
 		{
			outlog << "At line no: " << lines << " type_specifier : VOID " << endl << endl;
			outlog << "void" << endl << endl;
			
			$$ = new symbol_info("void", "type");
			current_type = "void";
	    }
 		;

declaration_list : declaration_list COMMA ID
		  {
            // Check if variable already declared in current scope
            if(is_variable_declared_current_scope($3->get_name())) {
                outerr << "At line no: " << lines << " Multiple declaration of variable " << $3->get_name() << endl << endl;
				outlog << "At line no: " << lines << " Multiple declaration of variable " << $3->get_name() << endl << endl;
                error_found = true;
                error_count++;
                $$ = new symbol_info($1->get_name() + "," + $3->get_name(), "decl_list");
            } else {
                // Create and insert new variable
                symbol_info* new_var = new symbol_info($3->get_name(), "ID", current_type);
                table->insert(new_var);
                $$ = new symbol_info($1->get_name() + "," + $3->get_name(), "decl_list");
            }
			outlog << "At line no: " << lines << " declaration_list : declaration_list COMMA ID " << endl << endl;
 		  	outlog << $1->get_name() + "," << $3->get_name() << endl << endl;
			$$ = new symbol_info($1->get_name() + "," + $3->get_name(), "decl_list");

 		  }
 		  | declaration_list COMMA ID LTHIRD CONST_INT RTHIRD //array after some declaration
 		  {
            // Check if array already declared in current scope
            if(is_variable_declared_current_scope($3->get_name())) {
                outerr << "At line no: " << lines << " Multiple declaration of variable " << $3->get_name() << endl << endl;
				outlog << "At line no: " << lines << " Multiple declaration of variable " << $3->get_name() << endl << endl;
                error_found = true;
                error_count++;
                $$ = new symbol_info($1->get_name() + "," + $3->get_name() + "[" + $5->get_name() + "]", "decl_list");
            } else {
                // Create and insert new array
                int size = stoi($5->get_name());
                symbol_info* new_array = new symbol_info($3->get_name(), "ID", current_type, size);
                table->insert(new_array);
                $$ = new symbol_info($1->get_name() + "," + $3->get_name() + "[" + $5->get_name() + "]", "decl_list");
            }

			outlog << "At line no: " << lines << " declaration_list : declaration_list COMMA ID LTHIRD CONST_INT RTHIRD " << endl << endl;
 		  	outlog << $1->get_name() + "," << $3->get_name() << "[" << $5->get_name() << "]" << endl << endl;
			$$ = new symbol_info($1->get_name() + "," + $3->get_name() + "[" + $5->get_name() + "]", "decl_list");
 		  }
 		  | ID
 		  {
            // Check if variable already declared in current scope
            if(is_variable_declared_current_scope($1->get_name())) {
                outerr << "At line no: " << lines << " Multiple declaration of variable " << $1->get_name() << endl << endl;
				outlog << "At line no: " << lines << " Multiple declaration of variable " << $1->get_name() << endl << endl;
                error_found = true;
                error_count++;
                $$ = new symbol_info($1->get_name(), "decl_list");
            } else {
                // Create and insert new variable
                symbol_info* new_var = new symbol_info($1->get_name(), "ID", current_type);
                table->insert(new_var);
                $$ = new symbol_info($1->get_name(), "decl_list");
            }
			outlog << "At line no: " << lines << " declaration_list : ID " << endl << endl;
			outlog << $1->get_name() << endl << endl;
			$$ = new symbol_info($1->get_name(), "decl_list");
 		  }
 		  | ID LTHIRD CONST_INT RTHIRD //array
 		  {

            // Check if array already declared in current scope
            if(is_variable_declared_current_scope($1->get_name())) {
                outerr << "At line no: " << lines << " Multiple declaration of variable " << $1->get_name() << endl << endl;
				outlog << "At line no: " << lines << " Multiple declaration of variable " << $1->get_name() << endl << endl;
                error_found = true;
                error_count++;
                $$ = new symbol_info($1->get_name() + "[" + $3->get_name() + "]", "decl_list");
            } else {
                // Create and insert new array
                int size = stoi($3->get_name());
                symbol_info* new_array = new symbol_info($1->get_name(), "ID", current_type, size);
                table->insert(new_array);
                $$ = new symbol_info($1->get_name() + "[" + $3->get_name() + "]", "decl_list");
            }

			outlog << "At line no: " << lines << " declaration_list : ID LTHIRD CONST_INT RTHIRD " << endl << endl;
			outlog << $1->get_name() << "[" << $3->get_name() << "]" << endl << endl;
			$$ = new symbol_info($1->get_name() + "[" + $3->get_name() + "]", "decl_list");
 		  }
 		  ;
 		  

statements : statement
	   {
	    	outlog << "At line no: " << lines << " statements : statement " << endl << endl;
			outlog << $1->get_name() << endl << endl;
			
			$$ = new symbol_info($1->get_name(), "stmnts");
	   }
	   | statements statement
	   {
	    	outlog << "At line no: " << lines << " statements : statements statement " << endl << endl;
			outlog << $1->get_name() << "\n" << $2->get_name() << endl << endl;
			
			$$ = new symbol_info($1->get_name() + "\n" + $2->get_name(), "stmnts");
	   }
	   ;
	   
statement : var_declaration
	  {
	    	outlog << "At line no: " << lines << " statement : var_declaration " << endl << endl;
			outlog << $1->get_name() << endl << endl;
			
			$$ = new symbol_info($1->get_name(), "stmnt");
	  }
	  | func_definition
	  {
	  		outlog << "At line no: " << lines << " statement : func_definition " << endl << endl;
            outlog << $1->get_name() << endl << endl;

            $$ = new symbol_info($1->get_name(), "stmnt");
	  		
	  }
	  | expression_statement
	  {
	    	outlog << "At line no: " << lines << " statement : expression_statement " << endl << endl;
			outlog << $1->get_name() << endl << endl;
			
			$$ = new symbol_info($1->get_name(), "stmnt");
	  }
	  | compound_statement
	  {
	    	outlog << "At line no: " << lines << " statement : compound_statement " << endl << endl;
			outlog << $1->get_name() << endl << endl;
			
			$$ = new symbol_info($1->get_name(), "stmnt");
	  }
	  | FOR LPAREN expression_statement expression_statement expression RPAREN statement
	  {
	    	outlog << "At line no: " << lines << " statement : FOR LPAREN expression_statement expression_statement expression RPAREN statement " << endl << endl;
			outlog << "for(" << $3->get_name() << $4->get_name() << $5->get_name() << ")\n" << $7->get_name() << endl << endl;
			
			$$ = new symbol_info("for(" + $3->get_name() + $4->get_name() + $5->get_name() + ")\n" + $7->get_name(), "stmnt");
	  }
	  | IF LPAREN expression RPAREN statement %prec LOWER_THAN_ELSE
	  {
	    	outlog << "At line no: " << lines << " statement : IF LPAREN expression RPAREN statement " << endl << endl;
			outlog << "if(" << $3->get_name() << ")\n" << $5->get_name() << endl << endl;
			
			$$ = new symbol_info("if(" + $3->get_name() + ")\n" + $5->get_name(), "stmnt");
	  }
	  | IF LPAREN expression RPAREN statement ELSE statement
	  {
	    	outlog << "At line no: " << lines << " statement : IF LPAREN expression RPAREN statement ELSE statement " << endl << endl;
			outlog << "if(" << $3->get_name() << ")\n" << $5->get_name() << "\nelse\n" << $7->get_name() << endl << endl;
			
			$$ = new symbol_info("if(" + $3->get_name() + ")\n" + $5->get_name() + "\nelse\n" + $7->get_name(), "stmnt");
	  }
	  | WHILE LPAREN expression RPAREN statement
	  {
	    	outlog << "At line no: " << lines << " statement : WHILE LPAREN expression RPAREN statement " << endl << endl;
			outlog << "while(" << $3->get_name() << ")\n" << $5->get_name() << endl << endl;
			
			$$ = new symbol_info("while(" + $3->get_name() + ")\n" + $5->get_name(), "stmnt");
	  }
	  | PRINTLN LPAREN ID RPAREN SEMICOLON
	  {
   	// Check if the ID is declared
	symbol_info* temp = new symbol_info($3->get_name(), "ID");
	symbol_info* found = table->lookup(temp);
	outlog << "Debug at line " << lines << ": PRINTLN lookup for " << $3->get_name() 
	       << ", found=" << (found ? "yes" : "no") 
	       << (found ? ", type=" + found->get_data_type() : "") << endl;
	delete temp;
	if (found == NULL) {
		outerr << "At line no: " << lines << " Undeclared variable " << $3->get_name() << endl << endl;
		outlog << "At line no: " << lines << " Undeclared variable " << $3->get_name() << endl << endl;
		error_found = true;
		error_count++;
			}
	  }
	  | RETURN expression SEMICOLON
	  {
	    	outlog << "At line no: " << lines << " statement : RETURN expression SEMICOLON " << endl << endl;
			outlog << "return " << $2->get_name() << ";" << endl << endl;
			
			$$ = new symbol_info("return " + $2->get_name() + ";", "stmnt");
	  }
	  ;
	  
expression_statement : SEMICOLON
			{
				outlog << "At line no: " << lines << " expression_statement : SEMICOLON " << endl << endl;
				outlog << ";" << endl << endl;
				
				$$ = new symbol_info(";", "expr_stmt");
	        }			
			| expression SEMICOLON 
			{
				outlog << "At line no: " << lines << " expression_statement : expression SEMICOLON " << endl << endl;
				outlog << $1->get_name() << ";" << endl << endl;
				
				$$ = new symbol_info($1->get_name() + ";", "expr_stmt");
	        }
			;
	  
variable : ID 	{	
	symbol_info* temp = new symbol_info($1->get_name(), "ID");
	symbol_info* found = table->lookup(temp);
	delete temp;
	if (found == NULL) {
		outerr << "At line no: " << lines << " Undeclared variable " << $1->get_name() << endl << endl;
		outlog << "At line no: " << lines << " Undeclared variable " << $1->get_name() << endl << endl;
		error_found = true;
		error_count++;
	}
	    outlog << "At line no: " << lines << " variable : ID " << endl << endl;
		outlog << $1->get_name() << endl << endl;
			
		$$ = new symbol_info($1->get_name(), "varbl");
		if (found) {
		$$->set_data_type(found->get_data_type());
	}
		
	 }	
	 | ID LTHIRD expression RTHIRD 
	 {

		symbol_info* temp = new symbol_info($1->get_name(), "ID");
		symbol_info* found = table->lookup(temp);
		delete temp;
		if (found == NULL) {
			outerr << "At line no: " << lines << " Undeclared variable " << $1->get_name() << endl << endl;
			error_found = true;
			error_count++;
		} else {
			if (!found->get_is_array()) {
				outerr << "At line no: " << lines << " variable is not of array type : " << $1->get_name() << endl << endl;
				outlog << "At line no: " << lines << " variable is not of array type : " << $1->get_name() << endl << endl;
				error_found = true;
				error_count++;
			}
			if ($3->get_data_type() != "int") {
			outerr << "At line no: " << lines << " array index is not of integer type : " << $1->get_name() << endl << endl;
			outlog << "At line no: " << lines << " array index is not of integer type : " << $1->get_name() << endl << endl;
			error_found = true;
			error_count++;
		}
	}

	 	outlog << "At line no: " << lines << " variable : ID LTHIRD expression RTHIRD " << endl << endl;
		outlog << $1->get_name() << "[" << $3->get_name() << "]" << endl << endl;
		
		$$ = new symbol_info($1->get_name() + "[" + $3->get_name() + "]", "varbl");
		if (found) {
		$$->set_data_type(found->get_data_type());
		}
	 }
	 ;
	 
expression : logic_expression
	   {
	    	outlog << "At line no: " << lines << " expression : logic_expression " << endl << endl;
			outlog << $1->get_name() << endl << endl;
			
			$$ = new symbol_info($1->get_name(), "expr");
			$$->set_data_type($1->get_data_type());
	   }
	   | variable ASSIGNOP logic_expression 	
	
		{	
			symbol_info* temp = new symbol_info($1->get_name(), "ID");
			symbol_info* found = table->lookup(temp);
			delete temp;
			if (found != NULL && found->get_is_array() && $1->get_name().find("[") == string::npos) {
				outerr << "At line no: " << lines << " variable is of array type : " << $1->get_name() << endl << endl;
				outlog << "At line no: " << lines << " variable is of array type : " << $1->get_name() << endl << endl;
				error_found = true;
				error_count++;
	}

			if ($3->get_data_type() == "void") {
				outerr << "At line no: " << lines << " operation on void type" << endl << endl;
				outlog << "At line no: " << lines << " operation on void type" << endl << endl;
				error_found = true;
				error_count++;
			} else if ($1->get_data_type() == "int" && $3->get_data_type() == "float" && $3->get_name().find("%") == string::npos) {
				outerr << "At line no: " << lines << " Warning: Assignment of float value into variable of integer type" << endl << endl;
				outlog << "At line no: " << lines << " Warning: Assignment of float value into variable of integer type" << endl << endl;
				error_found = true;
				error_count++;	
			}
			outlog << "At line no: " << lines << " expression : variable ASSIGNOP logic_expression " << endl << endl;
			outlog << $1->get_name() << "=" << $3->get_name() << endl << endl;
			$$ = new symbol_info($1->get_name() + "=" + $3->get_name(), "expr");
			$$->set_data_type($1->get_data_type());
		}
	   ;
			
logic_expression : rel_expression
	     {
	    	outlog << "At line no: " << lines << " logic_expression : rel_expression " << endl << endl;
			outlog << $1->get_name() << endl << endl;
			
			$$ = new symbol_info($1->get_name(), "lgc_expr");
			$$->set_data_type($1->get_data_type());
	     }	
		 | rel_expression LOGICOP rel_expression 
		 {
			if ($1->get_data_type() == "void" || $3->get_data_type() == "void") {
			outerr << "At line no: " << lines << " operation on void type" << endl << endl;
			outlog << "At line no: " << lines << " operation on void type" << endl << endl;
			error_found = true;
			error_count++;
			}
	    	outlog << "At line no: " << lines << " logic_expression : rel_expression LOGICOP rel_expression " << endl << endl;
			outlog << $1->get_name() << $2->get_name() << $3->get_name() << endl << endl;
			
			$$ = new symbol_info($1->get_name() + $2->get_name() + $3->get_name(), "lgc_expr");
			$$->set_data_type("int");
	     }	
		 ;
			
rel_expression	: simple_expression
		{
	    	outlog << "At line no: " << lines << " rel_expression : simple_expression " << endl << endl;
			outlog << $1->get_name() << endl << endl;
			
			$$ = new symbol_info($1->get_name(), "rel_expr");
			$$->set_data_type($1->get_data_type());
	    }
		| simple_expression RELOP simple_expression
		{

			if ($1->get_data_type() == "void" || $3->get_data_type() == "void") {
			outerr << "At line no: " << lines << " operation on void type" << endl << endl;
			outlog << "At line no: " << lines << " operation on void type" << endl << endl;
			error_found = true;
			error_count++;
			}

	    	outlog << "At line no: " << lines << " rel_expression : simple_expression RELOP simple_expression " << endl << endl;
			outlog << $1->get_name() << $2->get_name() << $3->get_name() << endl << endl;
			
			$$ = new symbol_info($1->get_name() + $2->get_name() + $3->get_name(), "rel_expr");
			$$->set_data_type("int");
	    }
		;
				
simple_expression : term
          {
	    	outlog << "At line no: " << lines << " simple_expression : term " << endl << endl;
			outlog << $1->get_name() << endl << endl;
			
			$$ = new symbol_info($1->get_name(), "simp_expr");
			$$->set_data_type($1->get_data_type());
			
	      }
		  | simple_expression ADDOP term 
		  {

			if ($1->get_data_type() == "void" || $3->get_data_type() == "void") {
			outerr << "At line no: " << lines << " operation on void type" << endl << endl;
			outlog << "At line no: " << lines << " operation on void type" << endl << endl;
			error_found = true;
			error_count++;
			}

	    	outlog << "At line no: " << lines << " simple_expression : simple_expression ADDOP term " << endl << endl;
			outlog << $1->get_name() << $2->get_name() << $3->get_name() << endl << endl;
			
			$$ = new symbol_info($1->get_name() + $2->get_name() + $3->get_name(), "simp_expr");
			string type = ($1->get_data_type() == "void" || $3->get_data_type() == "void") ? "void" :
			($1->get_data_type() == "int" && $3->get_data_type() == "int") ? "int" : "float";
	      }
		  ;
					
term :	unary_expression //term can be void because of un_expr->factor
     {
	    	outlog << "At line no: " << lines << " term : unary_expression " << endl << endl;
			outlog << $1->get_name() << endl << endl;
			
			$$ = new symbol_info($1->get_name(), "term");
			$$->set_data_type($1->get_data_type());
			
	 }
     |  term MULOP unary_expression
     {		
			if ($1->get_data_type() == "void" || $3->get_data_type() == "void") {
			outerr << "At line no: " << lines << " operation on void type" << endl << endl;
			outlog << "At line no: " << lines << " operation on void type" << endl << endl;
			error_found = true;
			error_count++;
			}

			if ($2->get_name() == "%" && ($1->get_data_type() != "int" || $3->get_data_type() != "int")) {
			outerr << "At line no: " << lines << " Modulus operator on non integer type" << endl << endl;
			outlog << "At line no: " << lines << " Modulus operator on non integer type" << endl << endl;
			error_found = true;
			error_count++;
		}

			if ($2->get_name() == "%" || $2->get_name() == "/") {
			outlog << "Debug at line " << lines << ": MULOP=" << $2->get_name() 
			       << ", unary_expression name=" << $3->get_name() 
			       << ", type=" << $3->get_type() 
			       << ", data_type=" << $3->get_data_type() << endl;
		}
		// Check for modulus or division by zero
		if ($3->get_name() == "0" && ($3->get_type() == "fctr" || $3->get_type() == "un_expr")) {
			if ($2->get_name() == "%") {
				outerr << "At line no: " << lines << " Modulus by 0" << endl << endl;
				outlog << "At line no: " << lines << " Modulus by 0" << endl << endl;
				error_found = true;
				error_count++;
			} else if ($2->get_name() == "/") {
				outerr << "At line no: " << lines << " Division by 0" << endl << endl;
				outlog << "At line no: " << lines << " Division by 0" << endl << endl;
				error_found = true;
				error_count++;
			}
		}

	    	outlog << "At line no: " << lines << " term : term MULOP unary_expression " << endl << endl;
			outlog << $1->get_name() << $2->get_name() << $3->get_name() << endl << endl;
			
			$$ = new symbol_info($1->get_name() + $2->get_name() + $3->get_name(), "term");
			string type = ($1->get_data_type() == "int" && $3->get_data_type() == "int") ? "int" : "float";
			$$->set_data_type(type);
			
	 }
     ;

unary_expression : ADDOP unary_expression  // un_expr can be void because of factor
		 {
	    	outlog << "At line no: " << lines << " unary_expression : ADDOP unary_expression " << endl << endl;
			outlog << $1->get_name() << $2->get_name() << endl << endl;
			
			$$ = new symbol_info($1->get_name() + $2->get_name(), "un_expr");
			$$->set_data_type($2->get_data_type());
	     }
		 | NOT unary_expression 
		 {	
			if ($2->get_data_type() == "void") {
			outerr << "At line no: " << lines << " operation on void type" << endl << endl;
			outlog << "At line no: " << lines << " operation on void type" << endl << endl;
			error_found = true;
			error_count++;
			}
	    	outlog << "At line no: " << lines << " unary_expression : NOT unary_expression " << endl << endl;
			outlog << "!" << $2->get_name() << endl << endl;
			
			$$ = new symbol_info("!" + $2->get_name(), "un_expr");
			$$->set_data_type($2->get_data_type());
	     }
		 | factor 
		 {
	    	outlog << "At line no: " << lines << " unary_expression : factor " << endl << endl;
			outlog << $1->get_name() << endl << endl;
			
			$$ = new symbol_info($1->get_name(), "un_expr");
			$$->set_data_type($1->get_data_type());
	     }
		 ;
	
factor	: variable
    {
	    outlog << "At line no: " << lines << " factor : variable " << endl << endl;
		outlog << $1->get_name() << endl << endl;
			
		$$ = new symbol_info($1->get_name(), "fctr");
		symbol_info* var = table->lookup($1);
        if (var) {
            $$->set_data_type(var->get_data_type());
        }

	}
| ID LPAREN argument_list RPAREN
{
    outlog << "At line no: " << lines << " factor : ID LPAREN argument_list RPAREN " << endl << endl;
    outlog << $1->get_name() << "(" << $3->get_name() << ")" << endl << endl;
    $$ = new symbol_info($1->get_name() + "(" + $3->get_name() + ")", "fctr");
    symbol_info* temp = new symbol_info($1->get_name(), "ID");
    symbol_info* func = table->lookup(temp);
    delete temp;
    if (func == NULL) {
        outerr << "At line no: " << lines << " Undeclared function " << $1->get_name() << endl << endl;
		outlog << "At line no: " << lines << " Undeclared function " << $1->get_name() << endl << endl;
        error_found = true;
        error_count++;
    } else if (!func->get_is_function()) {
        outerr << "At line no: " << lines << " " << $1->get_name() << " is not a function" << endl << endl;
		outlog << "At line no: " << lines << " " << $1->get_name() << " is not a function" << endl << endl;
        error_found = true;
        error_count++;
    } else {
        $$->set_data_type(func->get_return_type());
        vector<pair<string, string>> params = func->get_parameters();
        vector<string> arg_types = $3->get_arg_types();
        if (arg_types.size() != params.size()) {
            outerr << "At line no: " << lines << " Inconsistencies in number of arguments in function call: " << $1->get_name() << endl << endl;
			outlog << "At line no: " << lines << " Inconsistencies in number of arguments in function call: " << $1->get_name() << endl << endl;
            error_found = true;
            error_count++;
        } else {
            string arg_list = $3->get_name();
            vector<string> arg_names;
            string current_arg;
            for (char c : arg_list) {
                if (c == ',') {
                    arg_names.push_back(current_arg);
                    current_arg.clear();
                } else {
                    current_arg += c;
                }
            }
            if (!current_arg.empty()) {
                arg_names.push_back(current_arg);
            }
            // Check each argument
            for (size_t i = 0; i < params.size() && i < arg_types.size() && i < arg_names.size(); i++) {
                symbol_info* arg_temp = new symbol_info(arg_names[i], "ID");
                symbol_info* arg_found = table->lookup(arg_temp);
                delete arg_temp;
                // Skip type mismatch if argument is an array (not an array element)
                if (arg_found != NULL && arg_found->get_is_array() && arg_names[i].find("[") == string::npos) {
                    continue; // Array error already reported by arguments rule
                }
                if (arg_types[i] != params[i].first && !(arg_types[i] == "float" && params[i].first == "int")) {
                    outerr << "At line no: " << lines << " argument " << (i + 1) << " type mismatch in function call: " << $1->get_name() << endl << endl;
					outlog << "At line no: " << lines << " argument " << (i + 1) << " type mismatch in function call: " << $1->get_name() << endl << endl;
                    error_found = true;
                    error_count++;
                }
                }
            }
        }
    }
	| LPAREN expression RPAREN
	{
	   	outlog << "At line no: " << lines << " factor : LPAREN expression RPAREN " << endl << endl;
		outlog << "(" << $2->get_name() << ")" << endl << endl;
		
		$$ = new symbol_info("(" + $2->get_name() + ")", "fctr");
		$$->set_data_type($2->get_data_type());
	}
	| CONST_INT 
	{
	    outlog << "At line no: " << lines << " factor : CONST_INT " << endl << endl;
		outlog << $1->get_name() << endl << endl;
			
		$$ = new symbol_info($1->get_name(), "fctr");
		$$->set_data_type("int");
	}
	| CONST_FLOAT
	{
	    outlog << "At line no: " << lines << " factor : CONST_FLOAT " << endl << endl;
		outlog << $1->get_name() << endl << endl;
			
		$$ = new symbol_info($1->get_name(), "fctr");
		$$->set_data_type("float");
	}
	| variable INCOP 
	{	
		if ($1->get_data_type() == "void") {
		outerr << "At line no: " << lines << " operation on void type" << endl << endl;
		outlog << "At line no: " << lines << " operation on void type" << endl << endl;
		error_found = true;
		error_count++;
		}

	    outlog << "At line no: " << lines << " factor : variable INCOP " << endl << endl;
		outlog << $1->get_name() << "++" << endl << endl;
			
		$$ = new symbol_info($1->get_name() + "++", "fctr");
		$$->set_data_type($1->get_data_type());
	}
	| variable DECOP
	{	
		if ($1->get_data_type() == "void") {
		outerr << "At line no: " << lines << " operation on void type" << endl << endl;
		outlog << "At line no: " << lines << " operation on void type" << endl << endl;
		error_found = true;
		error_count++;
		}
	    outlog << "At line no: " << lines << " factor : variable DECOP " << endl << endl;
		outlog << $1->get_name() << "--" << endl << endl;
			
		$$ = new symbol_info($1->get_name() + "--", "fctr");
		$$->set_data_type($1->get_data_type());
	}
	;
	
argument_list : arguments
    {
        outlog << "At line no: " << lines << " argument_list : arguments " << endl << endl;
        outlog << $1->get_name() << endl << endl;
            
        $$ = new symbol_info($1->get_name(), "arg_list");
        $$->set_arg_types($1->get_arg_types());
    }
    |
    {
        outlog << "At line no: " << lines << " argument_list :  " << endl << endl;
        outlog << "" << endl << endl;
            
        $$ = new symbol_info("", "arg_list");
        $$->set_arg_types(vector<string>());
    }
    ;

arguments : arguments COMMA logic_expression
    {
        outlog << "At line no: " << lines << " arguments : arguments COMMA logic_expression " << endl << endl;
        outlog << $1->get_name() << "," << $3->get_name() << endl << endl;
            
        $$ = new symbol_info($1->get_name() + "," + $3->get_name(), "arg");

	symbol_info* temp = new symbol_info($3->get_name(), "ID");
			symbol_info* found = table->lookup(temp);
			delete temp;
			if (found != NULL && found->get_is_array() && $3->get_name().find("[") == string::npos) {
				outerr << "At line no: " << lines << " variable is of array type : " << $3->get_name() << endl << endl;
				outlog << "At line no: " << lines << " variable is of array type : " << $3->get_name() << endl << endl;
				error_found = true;
				error_count++;
			}

        vector<string> arg_types = $1->get_arg_types();
        arg_types.push_back($3->get_data_type());
        $$->set_arg_types(arg_types);
    }
    | logic_expression
    {
        outlog << "At line no: " << lines << " arguments : logic_expression " << endl << endl;
        outlog << $1->get_name() << endl << endl;
            
        $$ = new symbol_info($1->get_name(), "arg");

		symbol_info* temp = new symbol_info($1->get_name(), "ID");
			symbol_info* found = table->lookup(temp);
			delete temp;
			if (found != NULL && found->get_is_array() && $1->get_name().find("[") == string::npos) {
				outerr << "At line no: " << lines << " variable is of array type : " << $1->get_name() << endl << endl;
				outlog << "At line no: " << lines << " variable is of array type : " << $1->get_name() << endl << endl;
				error_found = true;
				error_count++;
			}

        vector<string> arg_types = {$1->get_data_type()};
        $$->set_arg_types(arg_types);
    }
    ;

 

%%

int main(int argc, char *argv[])
{
	if(argc != 2) 
	{
		cout << "Please input file name" << endl;
		return 0;
	}
	yyin = fopen(argv[1], "r");
	outlog.open("22101016_21301200_log.txt", ios::trunc);
	outerr.open("22101016_21301200_error.txt", ios::trunc);
	
	if(yyin == NULL)
	{
		cout << "Couldn't open file" << endl;
		return 0;
	}

	// initialize the table
	table = new symbol_table(10);
	
	
	yyparse();
	
	// clean up
	delete table;
	
	outlog << endl << "Total lines: " << lines << endl;
	outerr << "Total errors: " << error_count << endl;
	outlog << "Total errors: " << error_count << endl;
	outlog.close();
	outerr.close();
	fclose(yyin);
	
	return 0;
}