import SysqCore
import Testing

struct SystemInfoTests {
    @Test func chipNameIsAppleSilicon() {
        #expect(SystemInfo.chipName().hasPrefix("Apple M"))
    }
}
