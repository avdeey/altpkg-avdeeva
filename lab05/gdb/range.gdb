set pagination off
set confirm off
break progression.c:13 if index >= 1 && index <= 3
commands
  silent
  printf "CHECK range index=%llu term=%lld\n", index, term
  continue
end
run 2 14 3 > /dev/null
