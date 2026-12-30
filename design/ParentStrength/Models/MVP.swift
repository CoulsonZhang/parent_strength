/// What this version shows. The code behind a switch that is off stays compiled and tested, so it can come back.
enum MVP {
    /// Round 21, owner decision: framework first, compliance later.
    /// Off hides the age question, the 69+ reminder, the check before every workout, the question about last
    /// time's ache, and the warning list on the preparation screen.
    /// Never hidden: 身体不舒服 on the pause screen, the spoken warning, and the question after someone stopped
    /// because they felt unwell or reported chest pain, breathlessness or dizziness.
    static let healthScreening = false
}
