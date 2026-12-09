import ArgumentParser
import SysqCore

/// The `--cpu`, `--gpu` and `--ane` flags shared by `monitor` and `calibrate`. No flag selects all three.
struct ProcessorSelection: ParsableArguments {
    @Flag(help: "Include the CPU (default: CPU, GPU and ANE).")
    var cpu = false

    @Flag(help: "Include the GPU (default: CPU, GPU and ANE).")
    var gpu = false

    @Flag(help: "Include the Neural Engine (default: CPU, GPU and ANE).")
    var ane = false

    /// The selected processors in display order.
    var processors: [Processor] {
        let selected = Processor.allCases.filter(self.isSelected)
        if selected.isEmpty == true {
            return Processor.allCases
        }

        return selected
    }

    private func isSelected(_ processor: Processor) -> Bool {
        switch processor {
            case .cpu:
                return self.cpu
            case .gpu:
                return self.gpu
            case .ane:
                return self.ane
        }
    }
}
