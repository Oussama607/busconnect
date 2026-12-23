// Obtenir tous les tickets
router.get("/", async (req, res) => {
  try {
    console.log("Récupération de tous les tickets");
    const tickets = await Ticket.find()
      .populate('utilisateur') // Populate the utilisateur field
      .populate('horaire');    // Populate the horaire field
    res.json(tickets);
  } catch (err) {
    // ... existing code ...
  }
}); 