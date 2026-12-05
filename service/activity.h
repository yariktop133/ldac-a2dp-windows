#pragma once

#include <chrono>
#include <cmath>
#include <cstddef>

// Only source PCM can keep the radio awake. An open endpoint, empty reads and
// generated keep-alive silence are not evidence that an application is playing.
class StreamActivity {
public:
    using Clock = std::chrono::steady_clock;

    void Observe(const float *samples, size_t count, float threshold, Clock::time_point now)
    {
        float peak = 0;
        for (size_t i = 0; i < count; ++i) {
            const float magnitude = std::fabs(samples[i]);
            if (magnitude > peak) peak = magnitude;
        }
        if (peak > recentPeak_) recentPeak_ = peak;
        if (peak > threshold) {
            lastSound_ = now;
            heardSound_ = true;
        }
    }

    float TakePeak() { float peak = recentPeak_; recentPeak_ = 0; return peak; }

    bool Active(Clock::time_point now, int holdSeconds) const
    {
        return heardSound_ && now - lastSound_ <= std::chrono::seconds(holdSeconds);
    }

private:
    Clock::time_point lastSound_{};
    bool heardSound_ = false;
    float recentPeak_ = 0;
};
