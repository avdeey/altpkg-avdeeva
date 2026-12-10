set pagination off
set confirm off
break progression.c:13 if index == 1
commands
  silent
  backtrace 3
  printf "CHECK condition index=%llu term=%lld step=%d\n", index, term, step
  continue
end
run 2 14 3 > /dev/null
