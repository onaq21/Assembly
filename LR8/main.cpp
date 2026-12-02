#include <fcntl.h>
#include <cstdint>
#include <cstring>
#include <iostream>
#include <string>
#include <vector>

using Bytes = std::vector<uint8_t>;

extern "C" {
int  getKey();
long sysOpen(const char* path, int flags, int mode);
long sysRead(long fd, void* buf, size_t len);
long sysWrite(long fd, const void* buf, size_t len);
long sysClose(long fd);
long sysUnlink(const char* path);

void caesar(const uint8_t*, uint8_t*, size_t, const uint8_t*, size_t, int);
void substitution(const uint8_t*, uint8_t*, size_t, const uint8_t*, size_t, int);
void transposition(const uint8_t*, uint8_t*, size_t, const uint8_t*, size_t, int);
}

using Cipher = void (*)(const uint8_t*, uint8_t*, size_t, const uint8_t*, size_t, int);
const Cipher CIPHERS[] = {caesar, substitution, transposition};

const int MAX_FAILS = 3;
const size_t HEADER = 14;

uint64_t hashKey(const std::string& key) {
  uint64_t h = 14695981039346656037ULL;
  for (unsigned char c : key) h = (h ^ c) * 1099511628211ULL;
  return h;
}

bool readFile(const std::string& path, Bytes& data) {
  long fd = sysOpen(path.c_str(), O_RDONLY, 0);
  if (fd < 0) return false;
  data.clear();
  uint8_t buf[512];
  long n;
  while ((n = sysRead(fd, buf, sizeof(buf))) > 0)
    data.insert(data.end(), buf, buf + n);
  sysClose(fd);
  return n == 0;
}

bool writeFile(const std::string& path, const Bytes& data) {
  long fd = sysOpen(path.c_str(), O_WRONLY | O_CREAT | O_TRUNC, 0600);
  if (fd < 0) return false;
  size_t done = 0;
  while (done < data.size()) {
    long n = sysWrite(fd, data.data() + done, data.size() - done);
    if (n <= 0) break;
    done += n;
  }
  sysClose(fd);
  return done == data.size();
}

std::string readLine(const char* prompt) {
  std::cout << prompt << std::flush;
  std::string s;
  std::getline(std::cin, s);
  return s;
}

std::string readKey() {
  std::cout << "Key: " << std::flush;
  std::string key;
  int c;
  while ((c = getKey()) != -1 && c != '\n') {
    if (c == 127 || c == 8) {
      if (!key.empty()) { key.pop_back(); std::cout << "\b \b"; }
    } else if (c >= 32 && c < 127) {
      key += static_cast<char>(c);
      std::cout << '*';
    }
    std::cout << std::flush;
  }
  std::cout << '\n';
  return key;
}

void editText(std::string& text) {
  std::cout << "Type lines. Commands: :q finish, :d delete last line\n";
  std::string line;
  while (std::getline(std::cin, line) && line != ":q") {
    if (line == ":d") {
      if (!text.empty()) {
        text.pop_back();
        size_t pos = text.rfind('\n');
        text.erase(pos == std::string::npos ? 0 : pos + 1);
      }
      std::cout << "--- text ---\n" << text;
    } else {
      text += line + '\n';
    }
  }
}

void saveFile(const std::string& text) {
  std::string path = readLine("File name: ");
  std::cout << "Method: 1-Caesar 2-Substitution 3-Transposition\n";
  int m = getKey() - '1';
  if (m < 0 || m > 2) { std::cout << "Wrong method\n"; return; }
  std::string key = readKey();
  if (key.empty()) { std::cout << "Empty key\n"; return; }

  Bytes data(HEADER + text.size());
  std::memcpy(data.data(), "ENC1", 4);
  data[4] = m;
  data[5] = 0;
  uint64_t h = hashKey(key);
  std::memcpy(&data[6], &h, 8);
  CIPHERS[m](reinterpret_cast<const uint8_t*>(text.data()), data.data() + HEADER,
    text.size(), reinterpret_cast<const uint8_t*>(key.data()), key.size(), 0);

  std::cout << (writeFile(path, data) ? "Saved\n" : "Write error\n");
}

void destroyFile(const std::string& path, size_t size) {
  writeFile(path, Bytes(size, 0));
  sysUnlink(path.c_str());
  std::cout << "Too many wrong keys. File destroyed!\n";
}

void openFile(std::string& text) {
  std::string path = readLine("File name: ");
  Bytes data;
  if (!readFile(path, data)) { std::cout << "Cannot read file\n"; return; }
  if (data.size() < HEADER || std::memcmp(data.data(), "ENC1", 4) != 0 || data[4] > 2) {
    std::cout << "Not an encrypted file\n";
    return;
  }
  uint64_t stored;
  std::memcpy(&stored, &data[6], 8);

  while (data[5] < MAX_FAILS) {
    std::string key = readKey();
    if (key.empty()) return;

    if (hashKey(key) == stored) {
      data[5] = 0;
      if (!writeFile(path, data)) std::cout << "Cannot reset counter\n";
      size_t len = data.size() - HEADER;
      Bytes plain(len);
      CIPHERS[data[4]](data.data() + HEADER, plain.data(), len,
        reinterpret_cast<const uint8_t*>(key.data()), key.size(), 1);
      text.assign(plain.begin(), plain.end());
      std::cout << "--- text ---\n" << text;
      return;
    }
    data[5]++;
    if (!writeFile(path, data)) { std::cout << "Write error\n"; return; }
    std::cout << "Wrong key. Attempts left: " << MAX_FAILS - data[5] << '\n';
  }
  destroyFile(path, data.size());
}

int main() {
  std::string text;
  while (true) {
    std::cout << "\n1-Edit 2-Show 3-Clear 4-Save 5-Open 0-Exit\n" << std::flush;
    switch (getKey()) {
      case '1': editText(text); break;
      case '2': std::cout << "--- text ---\n" << text; break;
      case '3': text.clear(); std::cout << "Cleared\n"; break;
      case '4': saveFile(text); break;
      case '5': openFile(text); break;
      case '0':
      case -1:  return 0;
    }
  }
}