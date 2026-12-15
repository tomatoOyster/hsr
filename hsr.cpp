// hsr - a tiny ASCII high-speed train for the terminal.
//
// C++11, no third-party dependencies. The only platform-specific headers are
// <windows.h> on Windows and <termios.h>/<sys/ioctl.h> on POSIX systems.
//
// The program draws a single high-speed train crossing the terminal. `-y N`
// selects a train style, and `-z` reverses the direction. It exits when the
// train has left the screen. Press Ctrl+C to stop early.

#ifdef _WIN32
#  define NOMINMAX
#  define WIN32_LEAN_AND_MEAN
#  include <windows.h>
#  include <fcntl.h>
#  include <io.h>
#else
#  include <sys/ioctl.h>
#  include <termios.h>
#  include <unistd.h>
#endif

#include <algorithm>
#include <cerrno>
#include <chrono>
#include <cmath>
#include <csignal>
#include <cstdio>
#include <cstdlib>
#include <cstring>
#include <string>
#include <thread>
#include <vector>

#ifndef ENABLE_VIRTUAL_TERMINAL_PROCESSING
#  define ENABLE_VIRTUAL_TERMINAL_PROCESSING 0x0004
#endif

namespace {

volatile std::sig_atomic_t g_interrupted = 0;

void onSignal(int) {
    g_interrupted = 1;
}

#ifdef _WIN32
BOOL WINAPI onConsoleEvent(DWORD event) {
    if (event == CTRL_C_EVENT || event == CTRL_BREAK_EVENT) {
        g_interrupted = 1;
        return TRUE;
    }
    return FALSE;
}
#endif

int envInt(const char* name, int fallback) {
    const char* value = std::getenv(name);
    if (value == nullptr || *value == '\0') {
        return fallback;
    }
    char* end = nullptr;
    long parsed = std::strtol(value, &end, 10);
    if (end == value || parsed <= 0) {
        return fallback;
    }
    if (parsed > 1000) {
        parsed = 1000;
    }
    return static_cast<int>(parsed);
}

#ifdef _WIN32
std::string toCrlf(const std::string& text) {
    std::string out;
    out.reserve(text.size() + text.size() / 16 + 8);
    for (std::size_t i = 0; i < text.size(); ++i) {
        if (text[i] == '\n') {
            out += '\r';
        }
        out += text[i];
    }
    return out;
}
#endif

class Terminal {
public:
    Terminal()
        : active_(false),
          interactive_(false),
          useAnsi_(false),
          width_(80),
          height_(24)
#ifdef _WIN32
          , out_(INVALID_HANDLE_VALUE),
          in_(INVALID_HANDLE_VALUE),
          oldOutMode_(0),
          oldInMode_(0),
          haveOutMode_(false),
          haveInMode_(false),
          cursorHidden_(false),
          haveCursorInfo_(false)
#else
          , termiosSaved_(false)
#endif
    {
#ifdef _WIN32
        std::memset(&oldCursorInfo_, 0, sizeof(oldCursorInfo_));
#else
        std::memset(&oldTermios_, 0, sizeof(oldTermios_));
#endif
    }

    ~Terminal() {
        stop();
    }

    bool start() {
        if (active_) {
            return true;
        }

#ifdef _WIN32
        return startWindows();
#else
        return startPosix();
#endif
    }

    void stop() {
        if (!active_) {
            return;
        }

#ifdef _WIN32
        stopWindows();
#else
        stopPosix();
#endif
        active_ = false;
    }

    void updateSize() {
        int w = 0;
        int h = 0;

#ifdef _WIN32
        if (interactive_ && out_ != INVALID_HANDLE_VALUE) {
            CONSOLE_SCREEN_BUFFER_INFO info;
            if (GetConsoleScreenBufferInfo(out_, &info)) {
                w = info.srWindow.Right - info.srWindow.Left + 1;
                h = info.srWindow.Bottom - info.srWindow.Top + 1;
            }
        }
#else
        struct winsize ws;
        std::memset(&ws, 0, sizeof(ws));
        if (ioctl(STDOUT_FILENO, TIOCGWINSZ, &ws) == 0 && ws.ws_col > 0 && ws.ws_row > 0) {
            w = static_cast<int>(ws.ws_col);
            h = static_cast<int>(ws.ws_row);
        }
#endif

        if (w <= 0 || h <= 0) {
            w = envInt("COLUMNS", 80);
            h = envInt("LINES", 24);
        }

        width_ = std::max(16, std::min(w, 500));
        height_ = std::max(4, std::min(h, 200));
    }

    int width() const { return width_; }
    int height() const { return height_; }

    void clearScreen() {
        if (!interactive_) {
            return;
        }
        if (useAnsi_) {
            static const char kClear[] = "\x1b[2J\x1b[H";
            writeBytes(kClear, sizeof(kClear) - 1);
            return;
        }
#ifdef _WIN32
        CONSOLE_SCREEN_BUFFER_INFO info;
        if (!GetConsoleScreenBufferInfo(out_, &info)) {
            return;
        }
        const DWORD cells = static_cast<DWORD>(info.dwSize.X) *
                            static_cast<DWORD>(info.dwSize.Y);
        const COORD home = {0, 0};
        DWORD written = 0;
        FillConsoleOutputCharacterA(out_, ' ', cells, home, &written);
        FillConsoleOutputAttribute(out_, info.wAttributes, cells, home, &written);
        SetConsoleCursorPosition(out_, home);
#endif
    }

    bool present(const std::string& frame) {
        if (!interactive_) {
            std::string out = frame;
            out += '\n';
            return writeBytes(out.data(), out.size());
        }

#ifdef _WIN32
        if (!useAnsi_) {
            const COORD home = {0, 0};
            SetConsoleCursorPosition(out_, home);
            const std::string out = toCrlf(frame);
            return writeBytes(out.data(), out.size());
        }
#endif

        std::string out;
        out.reserve(frame.size() + frame.size() / 16 + 8);
        out += "\x1b[H";
        for (std::size_t i = 0; i < frame.size(); ++i) {
            if (frame[i] == '\n') {
                out += '\r';
            }
            out += frame[i];
        }
        return writeBytes(out.data(), out.size());
    }

private:
    bool active_;
    bool interactive_;
    bool useAnsi_;
    int width_;
    int height_;

    bool writeBytes(const char* data, std::size_t length) {
#ifdef _WIN32
        if (interactive_ && out_ != INVALID_HANDLE_VALUE) {
            const char* cursor = data;
            std::size_t left = length;
            while (left > 0) {
                const DWORD chunk = static_cast<DWORD>(std::min<std::size_t>(left, 32768));
                DWORD written = 0;
                if (!WriteConsoleA(out_, cursor, chunk, &written, nullptr) || written == 0) {
                    return false;
                }
                cursor += written;
                left -= written;
            }
            return true;
        }
        const std::size_t written = std::fwrite(data, 1, length, stdout);
        std::fflush(stdout);
        return written == length;
#else
        const char* cursor = data;
        std::size_t left = length;
        while (left > 0) {
            const ssize_t written = ::write(STDOUT_FILENO, cursor, left);
            if (written < 0) {
                if (errno == EINTR) {
                    continue;
                }
                return false;
            }
            if (written == 0) {
                return false;
            }
            cursor += written;
            left -= static_cast<std::size_t>(written);
        }
        return true;
#endif
    }

#ifdef _WIN32
    bool startWindows() {
        out_ = GetStdHandle(STD_OUTPUT_HANDLE);
        in_ = GetStdHandle(STD_INPUT_HANDLE);

        DWORD outMode = 0;
        if (out_ != INVALID_HANDLE_VALUE && GetConsoleMode(out_, &outMode)) {
            interactive_ = true;
            oldOutMode_ = outMode;
            haveOutMode_ = true;

            DWORD mode = outMode | ENABLE_PROCESSED_OUTPUT |
                         ENABLE_VIRTUAL_TERMINAL_PROCESSING;
            if (SetConsoleMode(out_, mode)) {
                useAnsi_ = true;
                mode &= ~ENABLE_WRAP_AT_EOL_OUTPUT;
                SetConsoleMode(out_, mode);
            } else {
                mode = outMode & ~ENABLE_WRAP_AT_EOL_OUTPUT;
                SetConsoleMode(out_, mode);
            }

            CONSOLE_CURSOR_INFO cursorInfo;
            if (GetConsoleCursorInfo(out_, &cursorInfo)) {
                oldCursorInfo_ = cursorInfo;
                haveCursorInfo_ = true;
                CONSOLE_CURSOR_INFO hidden = cursorInfo;
                hidden.bVisible = FALSE;
                if (SetConsoleCursorInfo(out_, &hidden)) {
                    cursorHidden_ = true;
                }
            }

            DWORD inMode = 0;
            if (in_ != INVALID_HANDLE_VALUE && GetConsoleMode(in_, &inMode)) {
                oldInMode_ = inMode;
                haveInMode_ = true;
                SetConsoleMode(in_, inMode & ~(ENABLE_ECHO_INPUT | ENABLE_LINE_INPUT));
            }
        } else {
            interactive_ = false;
            useAnsi_ = false;
            _setmode(_fileno(stdout), _O_BINARY);
        }

        active_ = true;

        if (interactive_) {
            if (useAnsi_) {
                static const char kEnter[] =
                    "\x1b[?1049h\x1b[?25l\x1b[?7l\x1b[2J\x1b[H";
                writeBytes(kEnter, sizeof(kEnter) - 1);
            } else {
                clearScreen();
            }
        }
        return true;
    }

    void stopWindows() {
        if (interactive_ && useAnsi_) {
            static const char kLeave[] =
                "\x1b[?25h\x1b[?7h\x1b[2J\x1b[H\x1b[?1049l";
            writeBytes(kLeave, sizeof(kLeave) - 1);
        } else if (interactive_) {
            clearScreen();
            const COORD home = {0, 0};
            SetConsoleCursorPosition(out_, home);
        }

        if (cursorHidden_ && haveCursorInfo_) {
            SetConsoleCursorInfo(out_, &oldCursorInfo_);
            cursorHidden_ = false;
        }
        if (haveInMode_ && in_ != INVALID_HANDLE_VALUE) {
            SetConsoleMode(in_, oldInMode_);
            FlushConsoleInputBuffer(in_);
        }
        if (haveOutMode_ && out_ != INVALID_HANDLE_VALUE) {
            SetConsoleMode(out_, oldOutMode_);
        }
    }

    HANDLE out_;
    HANDLE in_;
    DWORD oldOutMode_;
    DWORD oldInMode_;
    bool haveOutMode_;
    bool haveInMode_;
    bool cursorHidden_;
    CONSOLE_CURSOR_INFO oldCursorInfo_;
    bool haveCursorInfo_;
#else
    bool startPosix() {
        interactive_ = isatty(STDOUT_FILENO) != 0;
        useAnsi_ = interactive_;

        if (isatty(STDIN_FILENO)) {
            if (tcgetattr(STDIN_FILENO, &oldTermios_) == 0) {
                termiosSaved_ = true;
                struct termios raw = oldTermios_;
                raw.c_lflag &= static_cast<tcflag_t>(~(ICANON | ECHO));
                raw.c_cc[VMIN] = 0;
                raw.c_cc[VTIME] = 0;
                tcsetattr(STDIN_FILENO, TCSANOW, &raw);
            }
        }

        active_ = true;
        if (interactive_) {
            static const char kEnter[] =
                "\x1b[?1049h\x1b[?25l\x1b[?7l\x1b[2J\x1b[H";
            writeBytes(kEnter, sizeof(kEnter) - 1);
        }
        return true;
    }

    void stopPosix() {
        if (interactive_) {
            static const char kLeave[] =
                "\x1b[?25h\x1b[?7h\x1b[2J\x1b[H\x1b[?1049l";
            writeBytes(kLeave, sizeof(kLeave) - 1);
        }
        if (termiosSaved_) {
            tcsetattr(STDIN_FILENO, TCSANOW, &oldTermios_);
            termiosSaved_ = false;
        }
        if (interactive_) {
            tcflush(STDIN_FILENO, TCIFLUSH);
        }
    }

    bool termiosSaved_;
    struct termios oldTermios_;
#endif
};

struct Train {
    Train() : width(0), hasPantograph(false), pantoX(0) {}
    std::vector<std::string> rows;
    int width;
    bool hasPantograph;
    int pantoX;
};

void putText(std::vector<std::string>& grid, int y, int x, const std::string& text) {
    if (y < 0 || y >= static_cast<int>(grid.size()) || x >= static_cast<int>(grid[y].size())) {
        return;
    }
    if (x < 0) {
        if (static_cast<std::size_t>(-x) >= text.size()) {
            return;
        }
        putText(grid, y, 0, text.substr(static_cast<std::size_t>(-x)));
        return;
    }
    const int room = static_cast<int>(grid[y].size()) - x;
    const int count = std::min<int>(room, static_cast<int>(text.size()));
    for (int i = 0; i < count; ++i) {
        if (text[static_cast<std::size_t>(i)] != ' ') {
            grid[y][static_cast<std::size_t>(x + i)] = text[static_cast<std::size_t>(i)];
        }
    }
}

void replaceAll(std::string& text, const std::string& from, const std::string& to) {
    if (from.empty()) {
        return;
    }
    std::size_t position = 0;
    while ((position = text.find(from, position)) != std::string::npos) {
        text.replace(position, from.size(), to);
        position += to.size();
    }
}

void mirrorRow(std::string& row) {
    std::reverse(row.begin(), row.end());

    // These glyphs are not palindromes. Restore the readable form after
    // reversing the geometry.
    replaceAll(row, "]==[", "[==]");
    replaceAll(row, "]====[", "[====]");
    replaceAll(row, ")@(", "(@)");
    replaceAll(row, "]RSH[", "[HSR]");
    replaceAll(row, "]681Z[", "[Z186]");
    replaceAll(row, "]=[", "[=]");
    for (std::size_t i = 0; i < row.size(); ++i) {
        if (row[i] == '/') {
            row[i] = '\\';
        }
    }
}

std::string makeLowerLip(int width) {
    std::string lip;
    lip.reserve(static_cast<std::size_t>(width - 1));
    lip += '(';
    lip.append(static_cast<std::size_t>(width - 3), '_');
    lip += '|';
    return lip;
}

void addWheelGroups(std::vector<std::string>& rows, int y, int width,
                    const std::string& glyph, int step) {
    int lastX = -1000;
    for (int x = 4; x + static_cast<int>(glyph.size()) <= width - 2; x += step) {
        putText(rows, y, x, glyph);
        lastX = x;
    }
    const int rearX = width - 6 - static_cast<int>(glyph.size());
    if (rearX > lastX + static_cast<int>(glyph.size()) + 4) {
        putText(rows, y, rearX, glyph);
    }
}

void addRoofEquipment(std::vector<std::string>& rows, int startX, int step,
                      int width) {
    for (int x = startX; x + 3 <= width - 2; x += step) {
        putText(rows, 0, x, "[=]");
    }
}

void addBaseDoors(std::vector<std::string>& rows, int rowA, int rowB,
                  int firstX, int width) {
    for (int x = firstX; x + 1 < width - 1; x += 21) {
        putText(rows, rowA, x, "||");
        putText(rows, rowB, x, "||");
    }
}

Train makeStyle1(int availableWidth, bool z186) {
    // Original HSR silhouette. The renderer adds its pantograph and catenary.
    int windows = (availableWidth - 22) / 7;
    windows = std::max(1, std::min(windows, 14));

    const int width = 22 + windows * 7;
    std::vector<std::string> rows(7, std::string(static_cast<std::size_t>(width), ' '));

    // Rear edge.
    for (int y = 1; y <= 5; ++y) {
        rows[static_cast<std::size_t>(y)][static_cast<std::size_t>(width - 1)] = '|';
    }

    // Roof and the stepped bullet nose. The long ledges keep the profile
    // readable even though a terminal cell can only approximate a curve.
    putText(rows, 0, 22, std::string(static_cast<std::size_t>(width - 23), '_'));
    putText(rows, 1, 17, "____/");
    putText(rows, 2, 12, "____/");
    putText(rows, 3, 7, "____/");
    putText(rows, 4, 2, "__/");
    addRoofEquipment(rows, 30, 28, width);

    putText(rows, 5, 1, makeLowerLip(width));

    // A single row of windows keeps the long, low Shinkansen-like profile.
    for (int i = 0; i < windows; ++i) {
        putText(rows, 1, 24 + i * 7, "[==]");
    }
    putText(rows, 2, 18, "[==]");
    addBaseDoors(rows, 2, 3, 28, width);

    // Continuous lower livery line with the name on it.
    putText(rows, 4, 5, std::string(static_cast<std::size_t>(width - 6), '-'));
    putText(rows, 4, 2, "oo");
    putText(rows, 4, width / 2 - (z186 ? 5 : 4), z186 ? "[Z186]" : "[HSR]");

    addWheelGroups(rows, 6, width, "(@)  (@)", 20);

    Train train;
    train.rows.swap(rows);
    train.width = width;
    if (width >= 40) {
        train.hasPantograph = true;
        train.pantoX = 22 + (width - 22) / 2;
    }
    return train;
}

Train makeStyle2(int availableWidth) {
    // CR400AF-inspired: sharper nose, wide cab glazing, bold livery band.
    int windows = (availableWidth - 32) / 7;
    windows = std::max(1, std::min(windows, 14));

    const int width = 32 + windows * 7;
    std::vector<std::string> rows(7, std::string(static_cast<std::size_t>(width), ' '));

    for (int y = 1; y <= 5; ++y) {
        rows[static_cast<std::size_t>(y)][static_cast<std::size_t>(width - 1)] = '|';
    }

    putText(rows, 0, 24, std::string(static_cast<std::size_t>(width - 25), '_'));
    putText(rows, 1, 18, "_____/");
    putText(rows, 2, 13, "____/");
    putText(rows, 3, 8, "____/");
    putText(rows, 4, 4, "___/");
    addRoofEquipment(rows, 32, 28, width);
    putText(rows, 5, 1, makeLowerLip(width));

    // Wider cab glazing and a bold single livery band.
    putText(rows, 1, 26, "[====]");
    for (int i = 0; i < windows; ++i) {
        putText(rows, 1, 34 + i * 7, "[==]");
    }
    addBaseDoors(rows, 2, 3, 38, width);
    putText(rows, 4, 9, std::string(static_cast<std::size_t>(width - 10), '='));
    putText(rows, 4, 4, "oo");

    addWheelGroups(rows, 6, width, "O=O", 18);

    Train train;
    train.rows.swap(rows);
    train.width = width;
    return train;
}

Train makeStyle3(int availableWidth) {
    // CRH380A / E5-inspired: a very long, low nose.
    int windows = (availableWidth - 36) / 7;
    windows = std::max(1, std::min(windows, 14));

    const int width = 36 + windows * 7;
    std::vector<std::string> rows(7, std::string(static_cast<std::size_t>(width), ' '));

    for (int y = 1; y <= 5; ++y) {
        rows[static_cast<std::size_t>(y)][static_cast<std::size_t>(width - 1)] = '|';
    }

    putText(rows, 0, 30, std::string(static_cast<std::size_t>(width - 31), '_'));
    putText(rows, 1, 24, "______/");
    putText(rows, 2, 18, "______/");
    putText(rows, 3, 12, "_____/");
    putText(rows, 4, 6, "____/");
    addRoofEquipment(rows, 38, 28, width);
    putText(rows, 5, 1, makeLowerLip(width));

    for (int i = 0; i < windows; ++i) {
        putText(rows, 1, 38 + i * 7, "[==]");
    }
    putText(rows, 2, 26, "[==]");
    addBaseDoors(rows, 2, 3, 42, width);
    putText(rows, 4, 11, std::string(static_cast<std::size_t>(width - 12), '-'));
    putText(rows, 4, 6, "oo");

    addWheelGroups(rows, 6, width, "(@)  (@)", 20);

    Train train;
    train.rows.swap(rows);
    train.width = width;
    return train;
}

Train makeStyle4(int availableWidth) {
    // TGV Duplex-inspired: a tall body with two rows of windows.
    int windows = (availableWidth - 26) / 7;
    windows = std::max(1, std::min(windows, 14));

    const int width = 26 + windows * 7;
    std::vector<std::string> rows(9, std::string(static_cast<std::size_t>(width), ' '));

    for (int y = 1; y <= 7; ++y) {
        rows[static_cast<std::size_t>(y)][static_cast<std::size_t>(width - 1)] = '|';
    }

    putText(rows, 0, 22, std::string(static_cast<std::size_t>(width - 23), '_'));
    putText(rows, 1, 18, "____/");
    putText(rows, 2, 14, "____/");
    putText(rows, 3, 10, "____/");
    putText(rows, 4, 6, "____/");
    putText(rows, 5, 3, "__/");
    putText(rows, 6, 1, "__/");
    addRoofEquipment(rows, 30, 28, width);

    std::string lowerLip;
    lowerLip.reserve(static_cast<std::size_t>(width));
    lowerLip += '(';
    lowerLip.append(static_cast<std::size_t>(width - 2), '_');
    lowerLip += '|';
    putText(rows, 7, 0, lowerLip);

    for (int i = 0; i < windows; ++i) {
        putText(rows, 1, 28 + i * 7, "[==]");
        putText(rows, 4, 28 + i * 7, "[==]");
    }
    putText(rows, 2, 20, "[==]");
    addBaseDoors(rows, 2, 5, 32, width);
    putText(rows, 3, 15, std::string(static_cast<std::size_t>(width - 16), '-'));
    putText(rows, 6, 5, std::string(static_cast<std::size_t>(width - 6), '-'));
    putText(rows, 6, 1, "oo");

    addWheelGroups(rows, 8, width, "(@)  (@)", 20);

    Train train;
    train.rows.swap(rows);
    train.width = width;
    return train;
}

const int kDefaultCarWidth = 28;
const int kMinCarWidth = 8;
const int kMaxCarWidth = 999;
const int kCouplerWidth = 2;
const int kMaxCarsPerType = 999;
const int kMaxLoopCount = 1000000000;

std::string makeCarBodyRow(int width, char fill) {
    return "|" + std::string(static_cast<std::size_t>(width - 2), fill) + "|";
}

std::string makePassengerWindowRow(int width) {
    std::string row(static_cast<std::size_t>(width), ' ');
    row.front() = '|';
    row.back() = '|';

    // Keep the old 14-column car's two-window layout while spreading more
    // windows evenly across longer cars.
    const int windows = (width - 2) / 6;
    const int leftover = width - windows * 6;
    int x = 1 + leftover / 2;
    for (int i = 0; i < windows; ++i) {
        row.replace(static_cast<std::size_t>(x), 4, "[==]");
        x += 6;
    }
    return row;
}

std::string makeCarWheelsRow(int width) {
    std::string row(static_cast<std::size_t>(width), ' ');
    const std::string glyph = "(@)  (@)";
    auto place = [&row, &glyph](int x) {
        if (x >= 0 &&
            x + static_cast<int>(glyph.size()) <= static_cast<int>(row.size())) {
            row.replace(static_cast<std::size_t>(x), glyph.size(), glyph);
        }
    };

    if (width >= 24) {
        place(3);
        place(width - 11);
    } else if (width >= static_cast<int>(glyph.size())) {
        place((width - static_cast<int>(glyph.size())) / 2);
    }
    return row;
}

std::string makeCarRoof(int width) {
    std::string roof(static_cast<std::size_t>(width), '_');
    if (width >= 14) {
        const int x = (width - 3) / 2;
        roof.replace(static_cast<std::size_t>(x), 3, "[=]");
    }
    return roof;
}

std::vector<std::string> makePassengerCar(int height, int carWidth) {
    const std::string roof = makeCarRoof(carWidth);
    const std::string windowRow = makePassengerWindowRow(carWidth);
    const std::string wallRow = makeCarBodyRow(carWidth, ' ');
    const std::string dashRow = makeCarBodyRow(carWidth, '-');
    const std::string stripeRow = makeCarBodyRow(carWidth, '=');
    const std::string lowerRow = makeCarBodyRow(carWidth, '_');
    const std::string wheelsRow = makeCarWheelsRow(carWidth);
    std::string doorRow = wallRow;
    if (carWidth >= 20) {
        doorRow.replace(2, 2, "||");
        doorRow.replace(static_cast<std::size_t>(carWidth - 4), 2, "||");
    }

    if (height == 9) {
        return {
            roof,
            windowRow,
            doorRow,
            dashRow,
            windowRow,
            doorRow,
            stripeRow,
            lowerRow,
            wheelsRow
        };
    }
    return {
        roof,
        windowRow,
        doorRow,
        doorRow,
        stripeRow,
        lowerRow,
        wheelsRow
    };
}

std::vector<std::string> makeFreightCar(int height, int carWidth) {
    const std::string roof = makeCarRoof(carWidth);
    std::string cargo(static_cast<std::size_t>(carWidth - 4), '#');
    for (int i = 4; i + 1 < static_cast<int>(cargo.size()); i += 5) {
        cargo[static_cast<std::size_t>(i)] = '|';
    }
    const std::string cargoRow = "| " + cargo + " |";
    const std::string stripeRow = makeCarBodyRow(carWidth, '=');
    const std::string lowerRow = makeCarBodyRow(carWidth, '_');
    const std::string wheelsRow = makeCarWheelsRow(carWidth);

    if (height == 9) {
        return {
            roof,
            cargoRow,
            cargoRow,
            cargoRow,
            cargoRow,
            cargoRow,
            stripeRow,
            lowerRow,
            wheelsRow
        };
    }
    return {
        roof,
        cargoRow,
        cargoRow,
        cargoRow,
        stripeRow,
        lowerRow,
        wheelsRow
    };
}

void appendCars(Train& train, int passengerCars, int freightCars, int carWidth) {
    if (passengerCars <= 0 && freightCars <= 0) {
        return;
    }

    const int height = static_cast<int>(train.rows.size());
    const int baseWidth = train.width;
    const int carCount = passengerCars + freightCars;
    const int finalWidth = baseWidth + carCount * (kCouplerWidth + carWidth);
    std::vector<std::string> rows(static_cast<std::size_t>(height),
                                  std::string(static_cast<std::size_t>(finalWidth), ' '));
    for (int y = 0; y < height; ++y) {
        rows[static_cast<std::size_t>(y)].replace(
            0, static_cast<std::size_t>(baseWidth), train.rows[static_cast<std::size_t>(y)]);
    }

    const std::vector<std::string> passenger = makePassengerCar(height, carWidth);
    const std::vector<std::string> freight = makeFreightCar(height, carWidth);
    int x = baseWidth;
    for (int i = 0; i < carCount; ++i) {
        const std::vector<std::string>& car =
            (i < passengerCars) ? passenger : freight;

        // A short drawbar between cars, aligned with the lower body lines.
        rows[static_cast<std::size_t>(height - 3)][static_cast<std::size_t>(x)] = '=';
        rows[static_cast<std::size_t>(height - 3)][static_cast<std::size_t>(x + 1)] = '=';
        rows[static_cast<std::size_t>(height - 2)][static_cast<std::size_t>(x)] = '_';
        rows[static_cast<std::size_t>(height - 2)][static_cast<std::size_t>(x + 1)] = '_';
        x += kCouplerWidth;

        for (int y = 0; y < height; ++y) {
            rows[static_cast<std::size_t>(y)].replace(
                static_cast<std::size_t>(x), static_cast<std::size_t>(carWidth),
                car[static_cast<std::size_t>(y)]);
        }
        x += carWidth;
    }

    train.rows.swap(rows);
    train.width = finalWidth;
}

const int kStyleCount = 4;

int styleMinWidth(int style) {
    switch (style) {
        case 2: return 41;
        case 3: return 45;
        case 4: return 35;
        case 1:
        default: return 31;
    }
}

int styleMinHeight(int style) {
    return style == 4 ? 10 : 8;
}

const char* styleName(int style) {
    switch (style) {
        case 2: return "CR400AF-style";
        case 3: return "CRH380A/E5-style";
        case 4: return "TGV Duplex-style";
        case 1:
        default: return "streamliner";
    }
}

Train makeTrain(int availableWidth, int style, bool moveRight, bool z186,
                int passengerCars, int freightCars, int carWidth) {
    Train train;
    switch (style) {
        case 2: train = makeStyle2(availableWidth); break;
        case 3: train = makeStyle3(availableWidth); break;
        case 4: train = makeStyle4(availableWidth); break;
        case 1:
        default: train = makeStyle1(availableWidth, z186); break;
    }

    appendCars(train, passengerCars, freightCars, carWidth);

    if (moveRight) {
        for (std::size_t i = 0; i < train.rows.size(); ++i) {
            mirrorRow(train.rows[i]);
        }
        if (train.hasPantograph) {
            train.pantoX = train.width - 1 - train.pantoX;
        }
    }
    return train;
}

std::string compactArt(int width, bool moveRight, bool z186) {
    const std::string badge = z186 ? "Z186" : "HSR";
    if (width >= 24) {
        return moveRight ? ("===[ " + badge + " ]==>")
                         : ("<==[ " + badge + " ]===");
    }
    return moveRight ? ("==[" + badge + "]==>")
                     : ("<==[" + badge + "]==");
}

class Canvas {
public:
    Canvas(int width, int height)
        : width_(width), height_(height),
          rows_(static_cast<std::size_t>(height), std::string(static_cast<std::size_t>(width), ' ')) {}

    void put(int y, int x, const std::string& text, bool opaque = false) {
        if (y < 0 || y >= height_ || text.empty()) {
            return;
        }
        int start = x;
        std::size_t offset = 0;
        if (start < 0) {
            offset = static_cast<std::size_t>(-start);
            start = 0;
            if (offset >= text.size()) {
                return;
            }
        }
        if (start >= width_) {
            return;
        }
        const std::size_t count = std::min<std::size_t>(
            text.size() - offset, static_cast<std::size_t>(width_ - start));
        for (std::size_t i = 0; i < count; ++i) {
            const char ch = text[offset + i];
            if (opaque || ch != ' ') {
                rows_[static_cast<std::size_t>(y)][static_cast<std::size_t>(start) + i] = ch;
            }
        }
    }

    void horizontalLine(int y, char ch) {
        if (y >= 0 && y < height_) {
            rows_[static_cast<std::size_t>(y)].assign(static_cast<std::size_t>(width_), ch);
        }
    }

    std::string str() const {
        std::string out;
        out.reserve(static_cast<std::size_t>(width_) * static_cast<std::size_t>(height_) +
                    static_cast<std::size_t>(height_));
        for (int y = 0; y < height_; ++y) {
            if (y != 0) {
                out += '\n';
            }
            out += rows_[static_cast<std::size_t>(y)];
        }
        return out;
    }

private:
    int width_;
    int height_;
    std::vector<std::string> rows_;
};

void drawSpeedLines(Canvas& canvas, int trainY, int width, double scroll,
                    bool moveRight, int extraAbove) {
    struct Layer {
        int above;
        int spacing;
        int baseLength;
        char ch;
        int shift;
    };
    const Layer layers[] = {
        {2, 19, 4, '-', 0},
        {4, 27, 5, '-', 9},
        {6, 37, 4, '_', 21}
    };

    for (std::size_t i = 0; i < sizeof(layers) / sizeof(layers[0]); ++i) {
        const Layer& layer = layers[i];
        const int y = trainY - layer.above - extraAbove;
        if (y < 0) {
            continue;
        }
        const int period = layer.spacing;
        int offset = static_cast<int>(
            std::fmod(scroll * (1.4 + 0.25 * static_cast<double>(i)),
                      static_cast<double>(period)));
        offset = (offset + layer.shift) % period;
        const int start = moveRight ? offset : -offset;
        for (int x = start; x < width; x += period) {
            canvas.put(y, x, std::string(static_cast<std::size_t>(layer.baseLength),
                                         layer.ch));
        }
    }

    // Little streaks immediately ahead of the nose and behind the tail are
    // added by renderFrame, where the train's position is known.
}

std::string renderFrame(int width, int height, const Train& train, int trainX,
                        double elapsed, bool moveRight, bool z186,
                        double columnsPerSecond) {
    Canvas canvas(width, height);

    if (train.width == 0) {
        // Compact fallback for very small terminals.
        const std::string art = compactArt(width, moveRight, z186);
        const int y = std::max(0, height / 2 - 1);
        canvas.put(y, trainX, art);
        canvas.horizontalLine(std::min(height - 1, y + 1), '=');
        return canvas.str();
    }

    const int bodyHeight = static_cast<int>(train.rows.size());
    const int railY = std::max(bodyHeight, std::min(height - 3, (height * 4) / 5));
    const int bodyY = railY - bodyHeight;
    const bool power = train.hasPantograph && bodyY >= 2;
    const int wireY = bodyY - 2;

    canvas.horizontalLine(railY, '=');

    if (power) {
        // Catenary wire and simple masts. The train is drawn opaquely below so
        // the masts disappear behind the body instead of showing through it.
        canvas.horizontalLine(wireY, '-');
        for (int mast = 14; mast < width; mast += 46) {
            canvas.put(wireY, mast, "+");
            for (int y = wireY + 1; y < railY; ++y) {
                canvas.put(y, mast, "|");
            }
        }
    }

    drawSpeedLines(canvas, bodyY, width, elapsed * columnsPerSecond, moveRight,
                   power ? 3 : 0);

    // Motion streaks beside the train at body level.
    if (!moveRight) {
        if (trainX > 4 && bodyY + 2 < height) {
            const int ahead = std::min(9, trainX - 2);
            canvas.put(bodyY + 2, trainX - ahead - 2,
                       std::string(static_cast<std::size_t>(ahead), '-'));
            if (bodyY + 4 < height) {
                canvas.put(bodyY + 4, trainX - ahead / 2 - 5,
                           std::string(static_cast<std::size_t>(ahead / 2), '-'));
            }
        }
        if (trainX + train.width + 2 < width && bodyY + 2 < height) {
            const int behind = std::min(9, width - (trainX + train.width + 2));
            canvas.put(bodyY + 2, trainX + train.width + 2,
                       std::string(static_cast<std::size_t>(behind), '-'));
        }
    } else {
        const int noseX = trainX + train.width - 1;
        if (noseX + 4 < width && bodyY + 2 < height) {
            const int ahead = std::min(9, width - noseX - 3);
            canvas.put(bodyY + 2, noseX + 2,
                       std::string(static_cast<std::size_t>(ahead), '-'));
            if (bodyY + 4 < height) {
                canvas.put(bodyY + 4, noseX + 5,
                           std::string(static_cast<std::size_t>(ahead / 2), '-'));
            }
        }
        if (trainX > 4 && bodyY + 2 < height) {
            const int behind = std::min(9, trainX - 2);
            canvas.put(bodyY + 2, trainX - behind - 2,
                       std::string(static_cast<std::size_t>(behind), '-'));
        }
    }

    for (std::size_t y = 0; y < train.rows.size(); ++y) {
        canvas.put(bodyY + static_cast<int>(y), trainX, train.rows[y], true);
    }

    if (power) {
        const int cx = trainX + train.pantoX;
        canvas.put(wireY, cx - 3, "======");
        canvas.put(wireY + 1, cx - 3, "/    \\");
        canvas.put(bodyY, cx - 5, "__/____\\__");
    }

    return canvas.str();
}

bool parseIntInRange(const char* value, long minimum, long maximum, int& result) {
    if (value == nullptr || *value == '\0') {
        return false;
    }
    char* end = nullptr;
    const long parsed = std::strtol(value, &end, 10);
    if (end == value || *end != '\0' || parsed < minimum || parsed > maximum) {
        return false;
    }
    result = static_cast<int>(parsed);
    return true;
}

void printUsage() {
    std::fprintf(stderr,
                 "usage: hsr [-z] [-y STYLE] [-x COUNT] [-c COUNT] [-hc COUNT] [-cl LENGTH] [-d 1..10] [-g]\n");
    std::fprintf(stderr, "styles: 1=%s, 2=%s, 3=%s, 4=%s\n",
                 styleName(1), styleName(2), styleName(3), styleName(4));
}

} // namespace

int main(int argc, char** argv) {
    bool moveRight = false;
    bool z186 = false;
    int style = 1;
    int loopCount = 1;
    int speedLevel = 5;
    int passengerCars = 0;
    int freightCars = 0;
    int carWidth = kDefaultCarWidth;

    for (int i = 1; i < argc; ++i) {
        if (std::strcmp(argv[i], "-z") == 0) {
            moveRight = true;
        } else if (std::strcmp(argv[i], "-Z186") == 0) {
            // Easter egg: replace the [HSR] badge with [Z186].
            z186 = true;
        } else if (std::strcmp(argv[i], "-y") == 0) {
            if (i + 1 >= argc) {
                std::fprintf(stderr, "hsr: -y requires a style number\n");
                printUsage();
                return 2;
            }
            int value = 0;
            if (!parseIntInRange(argv[++i], 1, kStyleCount, value)) {
                std::fprintf(stderr, "hsr: style must be between 1 and %d\n",
                             kStyleCount);
                printUsage();
                return 2;
            }
            style = value;
        } else if (std::strcmp(argv[i], "-x") == 0) {
            if (i + 1 >= argc) {
                std::fprintf(stderr, "hsr: -x requires a loop count\n");
                printUsage();
                return 2;
            }
            int value = 0;
            if (!parseIntInRange(argv[++i], 1, kMaxLoopCount, value)) {
                std::fprintf(stderr, "hsr: loop count must be between 1 and %d\n",
                             kMaxLoopCount);
                printUsage();
                return 2;
            }
            loopCount = value;
        } else if (std::strcmp(argv[i], "-d") == 0) {
            if (i + 1 >= argc) {
                std::fprintf(stderr, "hsr: -d requires a speed\n");
                printUsage();
                return 2;
            }
            int value = 0;
            if (!parseIntInRange(argv[++i], 1, 10, value)) {
                std::fprintf(stderr, "hsr: speed must be between 1 and 10\n");
                printUsage();
                return 2;
            }
            speedLevel = value;
        } else if (std::strcmp(argv[i], "-c") == 0) {
            if (i + 1 >= argc) {
                std::fprintf(stderr, "hsr: -c requires a passenger car count\n");
                printUsage();
                return 2;
            }
            int value = 0;
            if (!parseIntInRange(argv[++i], 0, kMaxCarsPerType, value)) {
                std::fprintf(stderr,
                             "hsr: passenger car count must be between 0 and %d\n",
                             kMaxCarsPerType);
                printUsage();
                return 2;
            }
            passengerCars = value;
        } else if (std::strcmp(argv[i], "-hc") == 0) {
            if (i + 1 >= argc) {
                std::fprintf(stderr, "hsr: -hc requires a freight car count\n");
                printUsage();
                return 2;
            }
            int value = 0;
            if (!parseIntInRange(argv[++i], 0, kMaxCarsPerType, value)) {
                std::fprintf(stderr,
                             "hsr: freight car count must be between 0 and %d\n",
                             kMaxCarsPerType);
                printUsage();
                return 2;
            }
            freightCars = value;
        } else if (std::strcmp(argv[i], "-cl") == 0) {
            if (i + 1 >= argc) {
                std::fprintf(stderr, "hsr: -cl requires a car length\n");
                printUsage();
                return 2;
            }
            int value = 0;
            if (!parseIntInRange(argv[++i], kMinCarWidth, kMaxCarWidth, value)) {
                std::fprintf(stderr,
                             "hsr: car length must be between %d and %d\n",
                             kMinCarWidth, kMaxCarWidth);
                printUsage();
                return 2;
            }
            carWidth = value;
        } else if (std::strcmp(argv[i], "-g") == 0) {
            // Reserved mute switch. Audio output is not implemented yet.
        } else {
            std::fprintf(stderr, "hsr: unknown option '%s'\n", argv[i]);
            printUsage();
            return 2;
        }
    }

#ifdef _WIN32
    SetConsoleCtrlHandler(onConsoleEvent, TRUE);
#else
    std::signal(SIGPIPE, SIG_IGN);
    std::signal(SIGHUP, onSignal);
#endif
    std::signal(SIGINT, onSignal);
    std::signal(SIGTERM, onSignal);

    Terminal terminal;
    if (!terminal.start()) {
        return 1;
    }
    terminal.updateSize();

    const double columnsPerSecond =
        34.0 * static_cast<double>(speedLevel) / 5.0;
    int completedLoops = 0;
    bool firstRun = true;

    while (!g_interrupted && completedLoops < loopCount) {
        if (!firstRun) {
            terminal.clearScreen();
            std::this_thread::sleep_for(std::chrono::milliseconds(180));
            if (g_interrupted) {
                break;
            }
        }
        firstRun = false;

        const std::chrono::steady_clock::time_point runStarted =
            std::chrono::steady_clock::now();
        std::chrono::steady_clock::time_point nextFrame = runStarted;

        int lastWidth = -1;
        int lastHeight = -1;
        Train train;
        double duration = 1.0;

        while (!g_interrupted) {
            terminal.updateSize();
            const int width = terminal.width();
            const int height = terminal.height();

            if (width != lastWidth || height != lastHeight) {
                if (lastWidth >= 0) {
                    terminal.clearScreen();
                }
                if (width >= styleMinWidth(style) &&
                    height >= styleMinHeight(style)) {
                    train = makeTrain(width - 2, style, moveRight, z186,
                                      passengerCars, freightCars, carWidth);
                } else {
                    train = Train();
                }
                lastWidth = width;
                lastHeight = height;

                const int trainWidth =
                    (train.width > 0)
                        ? train.width
                        : static_cast<int>(
                              compactArt(width, moveRight, z186).size());
                duration = (static_cast<double>(width) + trainWidth) /
                           columnsPerSecond;
                nextFrame = std::chrono::steady_clock::now();
            }

            const double elapsed = std::chrono::duration<double>(
                std::chrono::steady_clock::now() - runStarted).count();
            if (elapsed >= duration) {
                break;
            }

            const double progress =
                std::max(0.0, std::min(elapsed / duration, 1.0));
            const int activeTrainWidth =
                (train.width > 0)
                    ? train.width
                    : static_cast<int>(
                          compactArt(width, moveRight, z186).size());
            const double travel =
                static_cast<double>(width) + activeTrainWidth;
            const double trainX =
                moveRight
                    ? -(static_cast<double>(activeTrainWidth) - 1.0) +
                          progress * travel
                    : (width - 1) - progress * travel;
            const std::string frame =
                renderFrame(width, height, train,
                            static_cast<int>(std::lround(trainX)), elapsed,
                            moveRight, z186, columnsPerSecond);
            if (!terminal.present(frame)) {
                terminal.stop();
                return g_interrupted ? 130 : 0;
            }

            nextFrame += std::chrono::milliseconds(33);
            const std::chrono::steady_clock::time_point now =
                std::chrono::steady_clock::now();
            if (nextFrame < now) {
                nextFrame = now;
            }
            std::this_thread::sleep_until(nextFrame);
        }

        if (g_interrupted) {
            break;
        }
        ++completedLoops;
    }

    terminal.stop();
    return g_interrupted ? 130 : 0;
}
