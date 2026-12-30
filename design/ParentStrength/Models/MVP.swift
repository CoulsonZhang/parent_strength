/// What this version shows. The code behind a switch that is off stays compiled and tested, so it can come back.
enum MVP {
    /// Round 21, owner decision: framework first, compliance later.
    /// Off hides the age question, the 69+ reminder, the check before every workout, the question about last
    /// time's ache, and the warning list on the preparation screen.
    /// Never hidden: 身体不舒服 on the pause screen, the spoken warning, and the question after someone stopped
    /// because they felt unwell or reported chest pain, breathlessness or dizziness.
    static let healthScreening = false
    /// Round 38, owner decision: nobody is asked whose phone this is until family phones can be connected.
    /// Off, a new phone belongs to the person who trains on it, and settings has no row for it. Phones that already
    /// answered keep their answer, and a family phone can still be changed from the family page.
    static let asksRole = false
}
