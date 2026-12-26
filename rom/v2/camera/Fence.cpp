/*
 * Copyright (C) 2018 The LineageOS Project
 *
 * Licensed under the Apache License, Version 2.0 (the "License");
 * you may not use this file except in compliance with the License.
 * You may obtain a copy of the License at
 *
 *      http://www.apache.org/licenses/LICENSE-2.0
 *
 * Unless required by applicable law or agreed to in writing, software
 * distributed under the License is distributed on an "AS IS" BASIS,
 * WITHOUT WARRANTIES OR CONDITIONS OF ANY KIND, either express or implied.
 * See the License for the specific language governing permissions and
 * limitations under the License.
 */

/*
 * T813TUNE: Android 7's android::Fence for Samsung's camera HAL.
 *
 * The HAL allocates Fence itself (8 bytes: reference count, fd) and has sp<Fence> inlined (count at offset 0).
 * Android 14's Fence has a vtable in front and is 12 bytes: its constructor wrote the fd over the next heap block
 * (GraphicBufferMapper::mMapper -> provider SIGSEGV), and the count was never found, so every fence fd leaked.
 *
 * The class is called F3nce and the HAL's three imports are renamed to match (same length). It must not be called
 * Fence: libgui is loaded together with the HAL and would pick up these symbols instead of libui's.
 */

#include <errno.h>
#include <stdint.h>
#include <unistd.h>

#include <android/sync.h>

extern "C" int sync_wait(int fd, int timeout);

namespace android {

class F3nce {
public:
    explicit F3nce(int fenceFd);
    ~F3nce();
    int32_t wait(int timeout);

private:
    volatile int32_t mCount;  // changed by the HAL's inlined sp<Fence>
    int mFenceFd;
};

static_assert(sizeof(F3nce) == 8, "must match the HAL's operator new(8)");

F3nce::F3nce(int fenceFd) : mCount(0), mFenceFd(fenceFd) {}

F3nce::~F3nce() {
    if (mFenceFd != -1) close(mFenceFd);
}

int32_t F3nce::wait(int timeout) {
    if (mFenceFd == -1) return 0;
    return sync_wait(mFenceFd, timeout) < 0 ? -errno : 0;
}

}  // namespace android