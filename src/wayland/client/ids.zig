pub const Ids = struct {
    nextId: u32,

    pub fn newId(self: *Ids) u32 {
        const id = self.nextId;
        self.nextId = self.nextId +% 1;
        return id;
    }
};
