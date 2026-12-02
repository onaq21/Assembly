FROM gcc:14
WORKDIR /lab
COPY . .
RUN g++ -Wall main.cpp asm.s -o editor
CMD ["./editor"]