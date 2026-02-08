`ifdef VERILATOR
    `include "test/func_coverage/int_comp_cov.sv"
    `include "include/param.sv"
    `include "src/alu_operators/int_comp.sv"
`endif 

`timescale 1ns/100ps
import int_comp_pkg::*;
import param::*;
module int_comp_test;
    
    /*
    
        Ito na yung mismong testbench
        Yung int_comp_cov.sv ay yung pinaglagyan q ng class na int_comp_cov for readability

        Para irun to:
            COMPILATION COMMAND:
                    verilator -binary --cc -j 20 ./test/int_comp_test.sv --assert -Wno-WIDTHTRUNC -Wno-WIDTHEXPAND -Wno-MODDUP -Wno-WIDTHCONCAT -Wno-LATCH -Wno-ALWCOMBORDER -Wno-UNOPTFLAT -Wno-TIMESCALEMOD --timing +define+PARTIAL_COV+TIMEOUT --coverage
                                                 |---------------------|                                                                                                                                              |--------------------------|
                                        directory ng gusto mong itest na test bench                                                                                                                   ito ung para sa conditional compilation ng mga ifdef shits
                                                                                                                                                                                                      lagay ka na lang ng + tas yung MACRO if may idadagdag ka pa

            RUN COMMAND: format -> obj_dir/V(name_ng_tb)
                    obj_dir/Vint_comp_test
                    
            If gusto mong irun shea with multiple seeds
                EXECUTABLE COMMAND (one-time lang):
                    chmod +x mul_seed.sh
                RUN COMMAND:
                    ./mul_seed.sh  number_of_seeds  V(name_ng_tb)
                        Example: mul_seed.sh 10 Vint_comp_test
            
            Ano yung seeds?
                Bale sila ung identifier kung anong sequence ng number ang ilalabas ng randomize
                Technically kasi hindi talaga purely random ang nilalabas na values, they are called pseudo-random numbers
                So kada irurun mo lang shea gamit ung run command na obj_dir shit ang gamit, isang seed lang ang ginagamit mo and by default 1 ang seed
                So meaning, pare parehas yung sequence ng values na ilalabas ni randomize.
                Example: seed ay 1 (default)
                                    op_a        op_b        ctrl
                1st randomize       25          95          5
                2nd randomize       39          64          3
                3rd randomize       29223       29329       6
                ...
                    Example lang yan ha, eme eme lang ung values na nilagai q jan pero hindi necessary na yan nga ang lalabas sa default seed

                So kapag nirun mo ng ilang beses ang simulation gamit ung obj_dir, makikita mo na lahat ng simulation na yon 
                ay pare parehas talaga sila ng sequence na ginenerate na inputs

                Pero kapag iba na ung seed value, iba na ung sequence na lalabas. For example ganto na :
                                    op_a        op_b        ctrl
                1st randomize       61          8           1
                2nd randomize       2835        1           2
                3rd randomize       219         6533        2
                ...

                Para mas makita mo, try mong ibahin ung TESTNUM don sa loob ng for-loop ng do-while loop into 10, like as in papaltan mo ng 10 ung TESTNUM
                Tas icompile mo shea na meron "+PASS" kadikit nung TIMEOUT

                Tas pagnirun mo gamit ung obj_dir, ganto mo shea irun
                    obj_dir/Vint_comp_test +verilator+seed+1

                Check mo ung mga inputs na igegenerate niya
                Tas run mo uli ng ilang beses gamit pa rin ung command sa line 59
                Makikita mo na same na same pa rin ung sequence ng inputs

                Tas try mo naman na gawing
                    obj_dir/Vint_comp_test +verilator+seed+2
                Makikita mo na iba na ung sequence ng inputs don sa mga naunang simulation na ang gamit ay seed na 1

                Essential ang seeding para macheck mo yung behavior ng design mo sa ibang seed value, kasi possible na
                    nagwowork ung design mo sa seed=1 pero what if hindi pala shea nagwowork sa ibang seed value (been there actually HAHAHAHAHAHA)

                And para hindi ka na mahirapan na irun ung simulation na may ibat ibang seed value, gamitin mo yung nasa line 26 (one-time) tas line 29
*/                                                                                                                                                                                      

    bit [31:0] out;     
    bit [31:0] x_out;

    /*
        Ito ung pagiinstantiate ng class na int_comp_cov kasi nga isa lang din talaga sheang datatype
        So ang syntax is:
            class_name instance_name = new();
            
    */
    int_comp_cov comp = new();

    ///////////////////////////
    //  INSTANTIATED MODULE  //
    ///////////////////////////
    
    int_comp dut (  .opa_i(comp.op_a),
                    .opb_i(comp.op_b),
                    .ctrl_i(comp.ctrl),
                    .out(out));
    
    /*
        TIMEOUT MECHANISM
        Ang purpose lang nito is if 100ms ay di pa rin tapos ang simulation, automatic na niyang tatapusin si simulation
        Tas ipiprint niya ung current na count ng bawat coverpoint
        Pwede mo baguhin si #100ms kung gusto mo
    */
    initial begin
        #100ms;
        $display("TIMEOUT");
        comp.print_cover();
        $finish();
    end


    /*
        Ito na ung usual na nakikita nating initial begin kay Ma'am Suman kung san ka naggegenerate ng inputs and tinitignan ung outputs
    */
    initial begin
        
        /*
            Naka do-while loop to kasi gusto q na if may coverpoint pa sa cov_array na less than MIN_COVER, hindi matatapos ang simulation
            Matatapos lang shea if lahat ng coverpoint sa cov_array ay > MIN_COVER na, or kapag umabot na sa #100ms ang simulation time
            Kasi meron nga tayong timeout mechanism don sa initial block sa taas.
        */
        do begin
            for (int i = 0; i < TESTNUM; i++) begin
                
                /*
                    Remember yung purpose ng pagdeclare ng variable as rand? Para to sa function na randomize()
                    Ang syntax ni randomize ay class_instance.randomize();

                    So kapag tinawag mo yang randomize(), maggegenerate shea ng random number don sa mga variables na declared as rand
                */
                void'(comp.randomize());


                /*
                    Ang purpose lang ng if-else na to ay para magkaron ng input na nagfafall under sa mga category na mahirap hulihin during
                    randomization. For example gusto mo si op_a ay 0, pero if magrarandomization ka, ang liit ng chance na si 0 ang magegenerate
                    kasi technically ang probability niya ay 1 out of 2^32. Try mo icomment_out ang mga if-else if na yan tas icompile at run mo
                    si tb. Makikita mo ung mga mahirap hulihin like 0 nga;

                    So ang ginawa q, nilagai q sila sa for loop, tas kada papasok ang value ng i don sa mga range of values na {[0:1000]} and shit,
                    ang igegenerate niyang value ng variable indicated sa loob ng if statement ay kung san man shea nakaequal. In the case nga ni
                    i na nasa loob ni range na 0 to 1000, si op_a ay magiging 2**32-1;

                    Take note na pwede ka pa rin mag-assign ng values sa mga variable na nakadeclare as rand.
                    Baka kasi isipin mo na nagbabago lang ang value niya if tinawag mo si randomize().
                    Naur ka jan te HAHAHAHHAHA kasi nagbebehave pa rin shea as a variable na pwede mong assign-an ng value
                    Ang benefit lang ng pagdeclare as rand is hindi ka na mahihirapang maggenerate ng random value ng variable na yon kasi 
                    si randomize() na ang gagawa non for you.

                    Also, if maga-access ka ng mga variables or functions na nasa loob ng class, ganto ang syntax:

                        Variable (Property na tinatawag)        : class_instance.property_name
                        Function / Tasks (Method na tinatawag)  : class_instance.method( argument_if_meron )

                */
                if (i inside {[0:1000]}) begin
                    comp.op_a = 2**32-1;
                end
                else if (i inside {[1001:2000]}) begin
                    comp.op_a = 2**32-1;
                    comp.op_b = 2**32-1;
                end
                else if (i inside {[2001:3000]}) begin
                    comp.op_a = 2**32-1;
                    comp.op_b = 0;
                end
                else if (i inside {[3001:4000]}) begin
                    comp.op_a = 0;
                    comp.op_b = 0;
                end
                else if (i inside {[4001:5000]}) begin
                    comp.op_a = 0;
                end
                else if (i inside {[5001:6000]}) begin
                    comp.op_a = -2**31;
                    comp.op_b = -2**31;
                end
                else if (i inside {[6001:7000]}) begin
                    comp.op_a = 2**31-1;
                    comp.op_b = 2**31-1;
                end
                else if (i inside {[7001:8000]}) begin
                    comp.op_a = -2**31;
                    comp.op_b = 0;
                end
                else if (i inside {[8001:9000]}) begin
                    comp.op_a = 2**31-1;
                    comp.op_b = -2**31;
                end
                else if (i inside {[9001:10000]}) begin
                    comp.op_a = 2**31-1;
                    comp.op_b = 0;
                end
                
                /*
                    Ito ung pagcall q kay GetExpected para igenerate yung expected output since nakapaggenerate na tayo ng input sa taas

                    Kung makikita mo, may argument sa loob ni GetExpected() na x_out. Kasi gusto q na kay x_out niya ilagai ung value ng x_out
                    na nasa loob ng GetExpected() don sa int_comp_cov.sv na file.

                    Take note na hindi necessary na kung ano man ang nandon sa loob ni GetExpected don sa int_comp_cov.sv na file ay yon
                    na din lagi ang ilalagai mong argument sa loob ni comp.GetExpected().

                    Kasi pwede din na kunwari if ang pangalan mo for expected output mo na nakadeclare sa module na to ay expected_output,
                    edi expected_output ang nasa loob ni GetExpected, like this:
                        comp.GetExpected(expected_output);

                */
                #1; comp.GetExpected(x_out);

                // Ito naman ung pagcall q kay sample() para icheck kung sang category nagfall under yung inputs
                #1; comp.sample();

                /*
                    Si assert ang nagchecheck kung same ba si output ni design at yung expected design
                    In this case, ang condition shempre is out == x_out kasi gusto natin na malaman kung equal ba
                    si output ni design at expected output

                    So kapag nasatisfy shea, gagawin niya ung nasa loob ni begin...end ni assert, and this means na tama ung output ni design
                    And kapag unsatisfied, meaning mali ung nilabas na output ni design (or sometimes mali din talaga ang pagkacode kay GetExpected
                        hence, mali si expected output, so be wary din HAHAHAHHAHA)
                        That is why nasa loob ni begin...end ni else ung pagdisplay ng inputs and outputs
                        Para makita mo kung sino ba talaga ung mali HAHAHAHAHAHA
                    
                    Kung mapapansin mo meron jang `ifdef at `endif. Yan ay ginagamit if gusto mong isama sa compilation uung nasa loob ni ifdef endif
                    Pano shea ginagawa??
                    Sa terminal shea, maglalagai ka ng ganto after nung compilation command sa taas "+define+MACRO"
                        Yung MACRO ay ung text sa tabi ni ifdef, for example PASS, so ganto shea "+define+PASS"
                    So kapag may ganyan mo sheang cinompile, meaning kasama si $display sa icocompile at kapag tuwing nagtutugma si output at x_out
                        ipiprint niya ung nasa loob ni display
                    Pero most of the time, hindi q na shea sinasama sa compilation, meaning hindi q nilalagai ung +define+PASS
                        kasi pampabagal shea ng simulation kasi need pang iprint ung mga nagpass
                        Gusto naman natin kasi most of the time is yung input na nagcause ng error na lang ang makita natin
                */
                assert (out == x_out) begin
                    `ifdef PASS
                        $display("PASSED -> CTRL: %d OpA: %b OpB: %b Out: %b", comp.ctrl, comp.op_a, comp.op_b, out);
                    `endif
                end
                else begin
                    int opa_disp    = (comp.ctrl inside {LTU, GTEQU})  ? $unsigned(comp.op_a)  : $signed(comp.op_a);
                    int opb_disp    = (comp.ctrl inside {LTU, GTEQU})  ? $unsigned(comp.op_b)  : $signed(comp.op_b);
                    int out_disp    = (comp.ctrl inside {MIN, MAX})    ? $signed(out)          : out;
                    int x_out_disp  = (comp.ctrl inside {MIN, MAX})    ? $signed(x_out)        : x_out;
                    $display("TEST FAILED");
                    $display("CTRL: %d OpA: %b OpB: %b", comp.ctrl, comp.op_a, comp.op_b);
                    $display("CTRL: %d OpA: %d OpB: %d", comp.ctrl, opa_disp, opb_disp);
                    $display("         Out: %d", out_disp);
                    $display("Expected_Out: %d", x_out_disp);
                    $error("TEST FAILED");
                end

            end

            // Ito naman is para iprint yung partial coverage result kada matatapos ung for loop
            `ifdef PARTIAL_COV
                comp.print_cover();
            `endif

        end
        while (comp.isCovered(MIN_COVER));

        // Makakapunta lang sa part na to si simulation if pass lahat ng input at lahat ng coverpoints sa cov_array ay > MIN_COVER
        comp.print_cover();
        $display("TEST PASSED");
        $display("See coverage_report/int_comp_cov.txt for the coverage results");
        $finish();
    end

endmodule