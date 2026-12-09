import Testing

extension Tag {
    /// Tests that read live IOReport counters. They run only with `SYSQ_HARDWARE_TESTS=1`.
    @Tag static var hardware: Self
}
