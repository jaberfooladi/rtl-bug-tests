// A left-justified column must not change the columns that follow it
module t;
  string s;
  string line;
  logic [7:0] a;
  initial begin
    s = $test$plusargs("other") ? "cd" : "ab";
    a = $test$plusargs("other") ? 8'h06 : 8'h05;
    line = $sformatf("[%-4s] [%b] [%h] [%4s]", s, a, a, s);
    $display("%s", line);
    if (line != "[ab  ] [00000101] [05] [  ab]") $stop;
    $finish;
  end
endmodule
