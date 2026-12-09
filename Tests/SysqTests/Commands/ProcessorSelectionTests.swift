import SysqCore
import Testing

@testable import sysq

struct ProcessorSelectionTests {
    @Test(arguments: [
        ([], [Processor.cpu, .gpu, .ane]),
        (["--gpu"], [.gpu]),
        (["--ane", "--cpu"], [.cpu, .ane]),
        (["--cpu", "--gpu", "--ane"], [.cpu, .gpu, .ane])
    ])
    func selectsProcessorsInDisplayOrder(arguments: [String], expected: [Processor]) throws {
        #expect(try ProcessorSelection.parse(arguments).processors == expected)
    }
}
