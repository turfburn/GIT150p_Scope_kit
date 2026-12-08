// Minimal test harness: CHECK(cond), CHECK_EQ(a, b), TEST(name) { ... }, RUN_TESTS().
#pragma once
#include <cstdio>
#include <functional>
#include <string>
#include <vector>

namespace chk {
struct T { const char *name; std::function<void()> fn; };
inline std::vector<T> &all() { static std::vector<T> v; return v; }
inline int &fails() { static int f = 0; return f; }
inline int &checks() { static int c = 0; return c; }
struct Reg { Reg(const char *n, std::function<void()> f) { all().push_back({n, f}); } };
}  // namespace chk

#define TEST(name) static void name(); static chk::Reg reg_##name(#name, name); static void name()
#define CHECK(c) do { ++chk::checks(); if (!(c)) { ++chk::fails(); \
  std::printf("  FAIL %s:%d  %s\n", __FILE__, __LINE__, #c); } } while (0)
#define CHECK_EQ(a, b) do { ++chk::checks(); auto va_ = (a); auto vb_ = (b); if (!(va_ == vb_)) { ++chk::fails(); \
  std::printf("  FAIL %s:%d  %s == %s  (%s vs %s)\n", __FILE__, __LINE__, #a, #b, \
              std::to_string(va_).c_str(), std::to_string(vb_).c_str()); } } while (0)
#define CHECK_STR(a, b) do { ++chk::checks(); std::string va_ = (a), vb_ = (b); if (va_ != vb_) { ++chk::fails(); \
  std::printf("  FAIL %s:%d  %s == %s\n    got:  %s\n    want: %s\n", __FILE__, __LINE__, #a, #b, va_.c_str(), vb_.c_str()); } } while (0)
#define CHECK_CONTAINS(hay, needle) do { ++chk::checks(); std::string h_ = (hay); if (h_.find(needle) == std::string::npos) { \
  ++chk::fails(); std::printf("  FAIL %s:%d  '%s' not in: %s\n", __FILE__, __LINE__, needle, h_.c_str()); } } while (0)

#define RUN_TESTS() int main() { \
  for (auto &t : chk::all()) { int f0 = chk::fails(); t.fn(); if (chk::fails() != f0) std::printf("  ^ in %s\n", t.name); } \
  std::printf("%-28s %d tests, %d checks, %d failed\n", __FILE__, (int)chk::all().size(), chk::checks(), chk::fails()); \
  return chk::fails() ? 1 : 0; }
