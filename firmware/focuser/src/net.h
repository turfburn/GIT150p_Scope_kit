// Wi-Fi (AP, optional STA first), Alpaca HTTP + UDP discovery, pad-link TCP server.
#pragma once
#include <string>
#include "alpaca.h"
#include "settings.h"

namespace net {
void begin(const Settings &s, AlpacaTarget &dev, const AlpacaServerInfo &info);
void poll();                         // call every loop: HTTP, discovery, pad socket
int clients();                       // stations on our AP (0 in STA mode)
const char *ip();
bool padConnected();
void setPadEnabled(bool on);          // off: no pad host is accepted and a connected one is dropped
uint32_t padGeneration();            // +1 each time a (new) host connects: send hello again
void padSend(const std::string &line);    // adds the newline; dropped if no client
bool padReadLine(std::string &line);      // one complete line from the host, if any
}  // namespace net
