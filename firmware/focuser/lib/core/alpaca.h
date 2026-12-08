// ASCOM Alpaca focuser + management API, transport-free (the HTTP/UDP sockets live in src/net.cpp).
// Contract only; implementation in alpaca.cpp, tests in test/test_alpaca.cpp.
#pragma once
#include <cstdint>
#include <string>
#include <utility>
#include <vector>

// What the router needs from the focuser. Positions here are ALPACA steps (see AlpacaFocuser).
struct AlpacaTarget {
  virtual ~AlpacaTarget() = default;
  virtual bool connected() const = 0;
  virtual void setConnected(bool on) = 0;
  virtual bool isMoving() = 0;
  virtual int32_t position() = 0;        // >= 0
  virtual int32_t maxStep() = 0;
  virtual int32_t maxIncrement() = 0;
  virtual double stepSizeUm() = 0;
  // 0 = ok, else an Alpaca error number (0x401 invalid value, 0x40B invalid operation, 0x500 ...).
  virtual int move(int32_t position) = 0;
  virtual int halt() = 0;
  virtual std::string refusedReason() = 0; // text for ErrorMessage when move() refuses
};

using Params = std::vector<std::pair<std::string, std::string>>;  // query string or form body

struct AlpacaResp {
  int http = 200;
  std::string body;
  const char *content_type = "application/json";
};

struct AlpacaServerInfo {
  std::string server_name = "ScopeFocuser";
  std::string manufacturer = "the author N. (DIY)";
  std::string version;           // cfg::FW_VERSION
  std::string location = "Virtuoso GTi 150P";
  std::string device_name = "ScopeFocuser";
  std::string unique_id;         // stable per board, e.g. from the MAC
};

// method: "GET" or "PUT" (case-insensitive). path: e.g. "/api/v1/focuser/0/position".
// Implements Focuser interface v3 + common members + /management/*. Unknown path -> HTTP 400 text.
// server_tid is incremented once per handled request.
AlpacaResp alpaca_handle(const std::string &method, const std::string &path, const Params &params,
                         AlpacaTarget &dev, const AlpacaServerInfo &info, uint32_t &server_tid);

// UDP discovery: true if the datagram is an Alpaca discovery request ("alpacadiscovery1").
bool alpaca_is_discovery(const char *buf, size_t n);
std::string alpaca_discovery_reply(uint16_t http_port);  // {"AlpacaPort":80}

// ---- Adapter: Focuser (internal µsteps) <-> Alpaca steps ----
// Alpaca step = 1 full step (cfg::ALPACA_USTEPS_PER_STEP µsteps), offset so 0 = the bottom stop (C3):
//   alpaca = round((internal - zero_us) / K), MaxStep = floor((soft_max - zero_us) / K), move p -> zero_us + p*K.
// UNCERTAIN(D2): full-step units (2026-11-19, the author OK'd); revisit after the first SharpCap AF run.
class Focuser;
class AlpacaFocuser : public AlpacaTarget {
 public:
  AlpacaFocuser(Focuser &f, int32_t zero_us) : f_(f), zero_(zero_us) {}
  void setZero(int32_t zero_us) { zero_ = zero_us; }  // bottom stop moved in Setup
  bool connected() const override { return connected_; }
  void setConnected(bool on) override { connected_ = on; }
  bool isMoving() override;
  int32_t position() override;
  int32_t maxStep() override;
  int32_t maxIncrement() override { return maxStep(); }
  double stepSizeUm() override;
  int move(int32_t position) override;
  int halt() override;
  std::string refusedReason() override;
 private:
  Focuser &f_;
  int32_t zero_;
  bool connected_ = false;
};
