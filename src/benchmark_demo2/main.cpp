#include <array>
#include <atomic>
#include <barrier>
#include <benchmark/benchmark.h>
#include <cassert>
#include <chrono>
#include <future>
#include <list>
#include <mutex>
#include <numeric>
#include <optional>
#include <print>
#include <random>
#include <ranges>
#include <semaphore>
#include <span>
#include <thread>
#include <vector>
#ifdef _WIN32
#include <windows.h>
#endif

#define USE_THREAD_PROCESS_AFFINITY 0

static const auto valuesToSearchSize = 1 << (24 - 0);

static void BM_ParallelSearch(benchmark::State &state)
{
#if USE_THREAD_PROCESS_AFFINITY
#ifdef _WIN32
  SetPriorityClass(GetCurrentProcess(), REALTIME_PRIORITY_CLASS);
  if (SetProcessAffinityMask(GetCurrentProcess(), 0x55555555) == 0) throw;
#endif
#endif
  const auto nThreads = state.range(0);
  const auto lookupTableSize = state.range(1);

  const auto lookupTable = [&]() {
    std::mt19937 mt19937(0xDBEEAEDF);
    std::uniform_int_distribution<int> uniform_dist;
    auto vec = std::views::iota(0, lookupTableSize) | std::views::transform([&](auto) { return uniform_dist(mt19937); })
               | std::ranges::to<std::vector>();
    std::ranges::sort(vec);
    return vec;
  }();
  const auto lookupTableChunks = lookupTable | std::views::chunk(lookupTableSize / nThreads);
  std::vector<std::span<int>> spans;
  std::vector<std::mutex> mutexes(static_cast<std::size_t>(nThreads));
  std::barrier barrierInit{ nThreads + 1 };
  std::barrier barrierStart{ nThreads + 1 };
  std::barrier barrierEnd{ nThreads + 1 };
  std::atomic_int total_count{ 0 };
  auto searchProc = [&](std::stop_token stoken, auto &&lookupTableChunk) {
    while (true) {
      barrierInit.arrive_and_wait();
      std::ranges::for_each(lookupTableChunk, [](auto val) { benchmark::DoNotOptimize(val); });
      barrierStart.arrive_and_wait();
      if (stoken.stop_requested()) { break; }
      int local_count = 0;
      std::vector<bool> spanProcessed(spans.size(), false);
      size_t spansProcessed{ 0 };
      while (spansProcessed < spans.size()) {
        for (auto [span, mutex, done] : std::views::zip(spans, mutexes, spanProcessed)) {
          if (done) { continue; }
          if (mutex.try_lock()) {
            std::scoped_lock lock{ std::adopt_lock, mutex };
            done = true;
            ++spansProcessed;
            if (span.empty()) { break; }
            span = std::span{ span.begin(), std::ranges::partition(span, [&](auto val) {
                               if (std::ranges::lower_bound(lookupTableChunk, val) != lookupTableChunk.end()) {
                                 ++local_count;
                                 return false;
                               }
                               return true;
                             }).begin() };
          }
        }
      }
      total_count += local_count;
      barrierEnd.arrive_and_wait();
    }
  };

  auto threads = lookupTableChunks | std::views::transform([&](auto &&lookupTableChunk) {
    return std::jthread{ searchProc, lookupTableChunk };
  }) | std::ranges::to<std::vector>();
#if USE_THREAD_PROCESS_AFFINITY
#ifdef _WIN32
  for (auto [threadIndex, thread] : std::views::enumerate(threads)) {
    SetThreadAffinityMask(thread.native_handle(), 1ULL << (2 * threadIndex));
  }
#endif
#endif
  std::vector<int> valuesToSearch;
  valuesToSearch.resize(valuesToSearchSize);
  const auto initialSpans =
    valuesToSearch | std::views::chunk(valuesToSearchSize / nThreads)
    | std::views::transform([](auto &&chunk) { return std::span{ chunk.begin(), chunk.end() }; })
    | std::ranges::to<std::vector>();

  for (auto _ : state) {
    std::mt19937 mt19937b(0xDEADBEEF);
    std::uniform_int_distribution<int> uniform_dist2;
    std::ranges::transform(valuesToSearch, valuesToSearch.begin(), [&](auto) { return uniform_dist2(mt19937b); });

    total_count = 0;
    benchmark::DoNotOptimize(total_count = 0);
    spans = initialSpans;
    barrierInit.arrive_and_wait();
    auto start = std::chrono::high_resolution_clock::now();
    barrierStart.arrive_and_wait();
    barrierEnd.arrive_and_wait();
    auto end = std::chrono::high_resolution_clock::now();
    auto elapsed_seconds = std::chrono::duration_cast<std::chrono::duration<double>>(end - start);
    state.SetIterationTime(elapsed_seconds.count());
  }
  for (auto &thread : threads) { thread.request_stop(); }
  barrierInit.arrive_and_wait();
  barrierStart.arrive_and_wait();
}


BENCHMARK(BM_ParallelSearch)->RangeMultiplier(2)->Ranges({{1, 16},{8 << 10, 2048 << 14}})->UseManualTime();

BENCHMARK_MAIN();