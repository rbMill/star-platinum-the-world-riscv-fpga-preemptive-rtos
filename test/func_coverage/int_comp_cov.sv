`ifdef VERILATOR
    `include "include/typedefs.sv"
    `include "include/param.sv"
`endif 

import typedefs::*;
import param::*;
package int_comp_pkg;

    class int_comp_cov;

        /*
            Kapag declared as rand ang isang variable ng isang class, magrarandomize shea ng
            value ng variable na yon kapag ginamit ang randomize() function
            Useful shea kung gusto mo na maggenerate ng random na value for that variable

            Yung bit naman is same lang ng logic, pero ang values lang ng bit ay either 1 or 0. Gamit shea sa mga testbenches.
            Yung logic naman ay 4 ang possible values: 1 , 0 , Z , X . Ito ang gamit sa mga design talaga pero pwede rin sa tb

            Yung icomp_ctrl_t naman is a custom name for a datatype, and typedef ang gamit to create such a name
            Example don sa typedefs.sv sa alu_operators ay ito:

                typedef enum logic [2:0] { LT, LTU, GTEQ, GTEQU, EQ, NEQ, MIN, MAX } icomp_ctrl_t;
                            |-----------|                                           |------------|
                           actual datatype                                        custom datatype name

                logic [2:0] talaga ung data type pero pinangalanan q lang na icomp_ctrl_t
                By convention, nilalagyan ng "_t" sa huli ung custom name para maidentify na typedef shea.

                Tas may enum jan, yan naman ay ginagamit if gusto mo lagyan ng name ung values ng logic[2:0]
                For example (magkakasunod shea kung pano dineclare don sa loob ng { } ):
                    000 or 0 - LT
                    001 or 1 - LTU
                    010 or 2 - GTEQ
                    ...
                    111 or 7 - MAX
                Pwede mong gamitin ung mga name na yan as a substitute for 0 to 7, see GetExpected function

                NOTE: Hindi need talaga ang enum sa typedef. Tulad ng pagtypedef q sa associative array on line 49.
        */
        rand bit [31:0]     op_a;
        rand bit [31:0]     op_b;
        rand icomp_ctrl_t   ctrl;


        /*
            Medyo advanced na ito pero basically gumawa aq ng associative array na ang pangalan ay assarray_t
            Then nilagay ko yung associative array na yan sa isa pang associative array na ang pangalan ay cov_array;
            Gagamitin to para sa functional coverage
        */
        typedef int assarray_t[string];
        assarray_t cov_array[icomp_ctrl_t];

        function new();
            // Ito ang constructor, pwede ka maglagai ng kung ano if ever man na may gusto kang gawin once iinstantiate ang class na to
            // In this case, ginawa qng 0 lahat ng laman ng associative array na cov_array
            for (int i = 0 ; i < 8; i++) begin
                cov_array[icomp_ctrl_t'(i)] = '{
                    "two_nz"    : 0,
                    "z_nz"      : 0,
                    "two_z"     : 0,
                    "two_mp"    : 0,
                    "mp_nz"     : 0,
                    "mp_z"      : 0,
                    "two_mn"    : 0,
                    "mn_nz"     : 0,
                    "mn_z"      : 0,
                    "mp_mn"     : 0,
                    "p_n"       : 0,
                    "p_p"       : 0,
                    "n_n"       : 0
                };
            end
        endfunction //new()

        /*
            Ito ung function na ginawa q to get the expected output
            I named it as GetExpected, and ikaw ang gagawa ng nakalagai dito, but shempre I did it for you na HAHAHAHA
            Icocode mo dito ung dapat behavior ng output mo given ung input
            Tas may void jan kasi hindi q shea gusto na magreturn ng value    

            Pansinin mo din yung case, instead of mga 0 to 7, ang gamit q ay ung LT, LTU, GTEQ... kasi naka enum shea              
        */
        function void GetExpected(output bit [31:0] x_out);
            
            case (ctrl)
                LT  : begin
                    x_out = $signed(op_a) < $signed(op_b);
                end 

                LTU : begin
                    x_out = $unsigned(op_a) < $unsigned(op_b);
                end

                GTEQ:begin
                    x_out = $signed(op_a) >= $signed(op_b);
                end

                GTEQU:begin
                    x_out = $unsigned(op_a) >= $unsigned(op_b);
                end

                EQ  :begin
                    x_out = op_a == op_b;
                end

                NEQ : begin
                    x_out = op_a != op_b;
                end

                MIN : begin
                    x_out = ($signed(op_a) > $signed(op_b)) ? op_b : op_a;
                end

                MAX : begin
                    x_out = ($signed(op_a) < $signed(op_b)) ? op_b : op_a;
                end
            endcase
            
        endfunction

        /*
            FUNCTIONAL COVERAGE
            - ito ung pagdetermine kung ung mga input mo ba ay nagfafall under sa mga category sa baba:
            - necessary to para malaman kung nagana ba ung design mo sa mga inputs under each category
            - kasi malay mo nagana si design sa mga input na non-zeroes, pero pag zeroes na ung input, mageerror na pala shea
            - we need to account ang mga ganitong scenarios, that is why we categorize yung inputs and cinacount natin each
                category para maensure na may pumasok na ganitong category ng input kay design at nag pass shea.
            - ang output ng functional coverage na to ay nasa folder na coverage_report tas int_comp_cov.txt
            - makikita mo ung bilang ng mga inputs under each category.

            1. LT
            1a. LT of 2 Non-zeroes
            1b. LT of 1 Zero and 1 Non-Zero
            1c. LT of 2 Zeroes
            1d. LT of 2 Most Positives
            1e. LT of 1 Most Positive and 1 Non-Zero
            1f. LT of 1 Most Positive and 1 Zero
            1g. LT of 2 Most Negatives
            1h. LT of 1 Most Negative and 1 Non-Zero
            1i. LT of 1 Most Negative and 1 Zero
            1j. LT of 1 Most Positive and 1 Most Negative
            1k. LT of 1 Positive and 1 Negative
            1l. LT of 2 Positives
            1m. LT of 2 Negatives

            Such combinations repeat on the next cases   
            2.   

            Under ng functional coverage, gumawa aq ng function na sample() para sabihin na uyyy tignan mo nga
            kung anong category yung input na narandomize ni class. Tas kung san man shea nagfall under,
            magpaplus 1 ung category na yon

            Dito papasok ung associative array kanina, dito nakastore ung count ng bawat category.
        */
        function void sample();

            /*
                Ito ung pagdeclare q ng mga condition for each category. Once masatisfy ung conditions na to,
                meaning yung input na yon ay nagfafall sa category na nasatisfy.
            */
            bit isUnsigned  = ctrl inside {LTU, GTEQU};

            // For Both Signed and Unsigned
            bit two_nz_cond = isUnsigned ? (($unsigned(op_a) != 0) && ($unsigned(op_b) != 0)) : (($signed(op_a) != 0) && ($signed(op_b) != 0));
            bit z_nz_cond   = isUnsigned ? (($unsigned(op_a) == 0) && ($unsigned(op_b) != 0)) : (($signed(op_a) == 0) && ($signed(op_b) != 0));
            bit two_z_cond  = isUnsigned ? (($unsigned(op_a) == 0) && ($unsigned(op_b) == 0)) : (($signed(op_a) == 0) && ($signed(op_b) == 0));
            bit two_mp_cond = isUnsigned ? (($unsigned(op_a) == 2**32-1) && ($unsigned(op_b) == 2**32-1))   : (($signed(op_a) == 2**31-1) && ($signed(op_b) == 2**31-1));
            bit mp_nz_cond  = isUnsigned ? (($unsigned(op_a) == 2**32-1) && ($unsigned(op_b) != 0))         : (($signed(op_a) == 2**31-1) && ($signed(op_b) != 0));
            bit mp_z_cond   = isUnsigned ? (($unsigned(op_a) == 2**32-1) && ($unsigned(op_b) == 0))         : (($signed(op_a) == 2**31-1) && ($signed(op_b) == 0));

            // For Signed Only
            bit two_mn_cond = (($signed(op_a) == -2**31)    && ($signed(op_b) == -2**31));
            bit mn_nz_cond  = (($signed(op_a) == -2**31)    && ($signed(op_b) != 0));
            bit mn_z_cond   = (($signed(op_a) == -2**31)    && ($signed(op_b) == 0));
            bit mp_mn_cond  = (($signed(op_a) == 2**31-1)   && ($signed(op_b) == -2**31));
            bit p_n_cond    = (($signed(op_a) > 0)          && ($signed(op_b) < 0));
            bit p_p_cond    = (($signed(op_a) > 0)          && ($signed(op_b) > 0));
            bit n_n_cond    = (($signed(op_a) < 0)          && ($signed(op_b) < 0));


            /*
                Dito naman ung part na ginamit ung mga conditions sa taas para icheck kung magpaplus 1 ba don sa
                specific portion ng associative array or hindi. That is why na ternary operation shea

                category_sa_cov_array = condition ? category_sa_cov_array + 1 : category_sa_cov_array;

            */
            // Both Unsigned and Signed
            cov_array[ctrl]["two_nz"] = two_nz_cond ? cov_array[ctrl]["two_nz"] + 1 : cov_array[ctrl]["two_nz"]; 
            cov_array[ctrl]["z_nz"  ] = z_nz_cond   ? cov_array[ctrl]["z_nz"  ] + 1 : cov_array[ctrl]["z_nz"  ];
            cov_array[ctrl]["two_z" ] = two_z_cond  ? cov_array[ctrl]["two_z" ] + 1 : cov_array[ctrl]["two_z" ]; 
            cov_array[ctrl]["two_mp"] = two_mp_cond ? cov_array[ctrl]["two_mp"] + 1 : cov_array[ctrl]["two_mp"];
            cov_array[ctrl]["mp_nz" ] = mp_nz_cond  ? cov_array[ctrl]["mp_nz" ] + 1 : cov_array[ctrl]["mp_nz" ]; 
            cov_array[ctrl]["mp_z"  ] = mp_z_cond   ? cov_array[ctrl]["mp_z"  ] + 1 : cov_array[ctrl]["mp_z"  ];

            /*
                Nagkaron lang to ng if else kasi may mga category na hindi nagaapply kay UNSIGNED operators like LTU and GTEQU
                Example, wala namang negative kasi si LTU at GTEQU, so ang ginawa q, ang value na niya agad ay ung minimun count
                na sinet q which is ung MIN_COVER na makikita mo sa test/packages/param.sv
            */
            if (!isUnsigned) begin
                // For Signed Only
                cov_array[ctrl]["two_mn"] = two_mn_cond ? cov_array[ctrl]["two_mn"] + 1 : cov_array[ctrl]["two_mn"]; 
                cov_array[ctrl]["mn_nz" ] = mn_nz_cond  ? cov_array[ctrl]["mn_nz" ] + 1 : cov_array[ctrl]["mn_nz" ]; 
                cov_array[ctrl]["mn_z"  ] = mn_z_cond   ? cov_array[ctrl]["mn_z"  ] + 1 : cov_array[ctrl]["mn_z"  ];  
                cov_array[ctrl]["mp_mn" ] = mp_mn_cond  ? cov_array[ctrl]["mp_mn" ] + 1 : cov_array[ctrl]["mp_mn" ];
                cov_array[ctrl]["p_n"   ] = p_n_cond    ? cov_array[ctrl]["p_n"   ] + 1 : cov_array[ctrl]["p_n"   ];
                cov_array[ctrl]["p_p"   ] = p_p_cond    ? cov_array[ctrl]["p_p"   ] + 1 : cov_array[ctrl]["p_p"   ];
                cov_array[ctrl]["n_n"   ] = n_n_cond    ? cov_array[ctrl]["n_n"   ] + 1 : cov_array[ctrl]["n_n"   ];
            end
            else begin
                cov_array[ctrl]["two_mn"] = MIN_COVER; 
                cov_array[ctrl]["mn_nz" ] = MIN_COVER;
                cov_array[ctrl]["mn_z"  ] = MIN_COVER;
                cov_array[ctrl]["mp_mn" ] = MIN_COVER;
                cov_array[ctrl]["p_n"   ] = MIN_COVER;
                cov_array[ctrl]["p_p"   ] = MIN_COVER;
                cov_array[ctrl]["n_n"   ] = MIN_COVER;
            end

        endfunction

        /*
            Ang purpose ng print cover na to ay idisplay yung laman ng associative array sa isang file
            In this case ang pangalan ng file ay int_comp_cov.txt under ng coverage_report na folder
            
            Take note na iba ang $fdisplay() at $display()

            Ang display ay sa terminal nagdidisplay
            Ang fdisplay ay sa specified na file mo dinidisplay, which in this case ay yun ngang int_comp_cov.txt

            Ang kaibahan pa ni fdisplay, kelangan mo munang gamitin si fopen para iopen yung file.array_buf
                Note: Hindi necessary na gumawa ka muna ng file. If wala sheang mahanap na ganong file, automatic
                      na sheang maggagawa ng file na yon sa directory na ini-specify mo sa loob ng $fopen()
            
            Tas if tapos ka na magdisplay ng gusto mong idisplay, gamitin mo lagi si $fclose para iclose yung
            binuksan mong file gamit si fopen. This is to ensure na hindi mo maiiwang bukas si file.
        */
        function void print_cover();

            int file = $fopen("coverage_report/int_comp_cov.txt");
            assarray_t array_buf;

            foreach (cov_array[CTRL]) begin
                $fdisplay(file);
                array_buf = cov_array[CTRL];
                foreach(array_buf[COVPOINT_KEY]) begin
                    $fdisplay(file, "CTRL: %d Coverpoint: %-8s -> Count: %d", CTRL, COVPOINT_KEY, array_buf[COVPOINT_KEY]);
                end
            end

            $fclose(file);

        endfunction

        /*
            Itong function na to is ginawa q lang to check if meron sa associative array na mas mababa don sa
            sinet na count for each coverpoint (ung sinabi kong category ng input, but take note na pwede ka rin gumawa
            ng category for outputs; and collectively, coverpoint ang tawag sa mga categories na to)
            
            Kung mapapansin mo instead of void, bit ung nakalagai sa function na to, kasi gusto q shea na magreturn ng value
            What I mean sa pagreturn ng value is kunwari you have a variable na :

                bit sample_return;

                tas kapag ginamit q si isCovered(), pwede q sheang iequate kay sample_return para ibigai ni isCovered kung ano man
                ang return value niya, which is makikita mo don sa line below na may "return zerocov_count != 0;"

                example syntax is

                sample_return = name_ng_instantiated_class.isCovered();

                So if may below na minimum count ng coverpoint sa array, meaning ang zerocov_count ay hindi na 0;

                So sample_return = 1, kasi nasatisfy ung condition na zerocov_count != 0;

                Ginamit q to don sa do while loop sa int_comp_test.sv            
        */
        function bit isCovered(int min_cover);

            int zerocov_count = 0;
            assarray_t array_buf;
            foreach(cov_array[CTRL]) begin
                array_buf = cov_array[CTRL];
                foreach(array_buf[COVPOINT_KEY]) begin
                    if (array_buf[COVPOINT_KEY] < min_cover) zerocov_count++;
                end
            end

            return zerocov_count != 0;
            
        endfunction

    endclass //int_comp_cov
    
endpackage