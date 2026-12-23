import { useEffect, useState } from "react";
import {
  Box,
  Grid,
  Card,
  Typography,
  CircularProgress,
  IconButton,
  useMediaQuery,
  useTheme,
  Button,
  Avatar,
  Badge,
  Paper,
  Fade,
  Slide,
  Zoom,
  Divider,
  List,
  ListItem,
  ListItemIcon,
  ListItemText,
  Chip,
  Tooltip,
  alpha,
  createTheme,
  ThemeProvider
} from "@mui/material";
import {
  DirectionsBus,
  Schedule,
  Person,
  LocationOn,
  Timeline,
  Settings,
  Notifications,
  Receipt,
  Dashboard as DashboardIcon,
  Refresh,
  Info,
  Warning,
  Check,
  TrendingUp,
  Brightness4,
  Brightness7,
  Search,
  Menu as MenuIcon,
  ChevronLeft,
  KeyboardArrowRight,
  History,
} from "@mui/icons-material";
import { styled } from "@mui/material/styles";
import { motion } from "framer-motion";

// Import services
import { getHoraires } from "../api/horaires";
import { getStations } from "../api/stations";
import { getBuses } from "../api/bus";
import { getUtilisateurs } from "../api/utilisateurs";
import { getLignes } from "../api/ligne";
import { getTickets } from "../api/tickets";

// Import des composants de sous-dashboard
import StationsDashboard from "./Stations";
import BusDashboard from "./Bus";
import HorairesDashboard from "./Horaires";
import Utilisateurs from "./Utilisateurs";
import Ligne from "./Ligne";
import NotificationsDashboard from "./Notifications";
import RecommandationsDashboard from "./Recommandations";
import Tickets from "./Tickets"; // Ajoutez cette ligne

import LogoImg from "../images/logo.png";

// Animation variants
const containerVariant = {
  hidden: { opacity: 0, y: 20 },
  visible: {
    opacity: 1,
    y: 0,
    transition: {
      delayChildren: 0.2,
      staggerChildren: 0.1,
    },
  },
};

const itemVariant = {
  hidden: { y: 20, opacity: 0 },
  visible: {
    y: 0,
    opacity: 1,
    transition: {
      type: "spring",
      stiffness: 100,
    },
  },
};

// Styled components
const StyledCard = styled(Card)(({ theme }) => ({
  height: "100%",
  transition: "all 0.4s cubic-bezier(0.4, 0, 0.2, 1)",
  borderRadius: "20px",
  overflow: "hidden",
  background: theme.palette.mode === "dark"
    ? "linear-gradient(145deg, #1e1e1e 0%, #2d2d2d 100%)"
    : "#ffffff",
  border: `1px solid ${theme.palette.mode === "dark"
    ? "rgba(255,255,255,0.05)"
    : "rgba(0,0,0,0.05)"}`,
  "&:hover": {
    transform: "translateY(-8px) scale(1.02)",
    boxShadow: "0 20px 40px rgba(0,0,0,0.15)",
  },
}));

const GradientCard = styled(StyledCard)(({ theme }) => ({
  background: `linear-gradient(135deg, ${theme.palette.primary.light}, ${theme.palette.primary.main})`,
  color: "white",
  padding: "1.5rem",
  position: "relative",
  overflow: "hidden",
  "&::before": {
    content: '""',
    position: "absolute",
    top: 0,
    right: 0,
    width: "100%",
    height: "100%",
    background: "url(\"data:image/svg+xml,%3Csvg width='20' height='20' viewBox='0 0 20 20' xmlns='http://www.w3.org/2000/svg'%3E%3Cg fill='%23ffffff' fill-opacity='0.03'%3E%3Cpath d='M0 0h20L0 20z'/%3E%3C/g%3E%3C/svg%3E\")",
    opacity: 0.3,
  },
}));

const AdminContainer = styled(Box)(({ theme }) => ({
  display: "flex",
  minHeight: "100vh",
  background: theme.palette.background.default,
}));

const AdminSidebar = styled(Box, { shouldForwardProp: (prop) => prop !== 'open' })(({ theme, open }) => ({
  width: open ? "280px" : "80px",
  background: theme.palette.mode === 'dark'
    ? 'linear-gradient(180deg,rgb(2, 53, 88) 0%,rgb(202, 33, 115) 100%)'
    : 'linear-gradient(180deg,rgb(99, 115, 176) 0%,rgb(73, 109, 193) 100%)',
  color: theme.palette.common.white,
  boxShadow: "4px 0 24px rgba(0, 0, 0, 0.08)",
  transition: "all 0.3s cubic-bezier(0.4, 0, 0.2, 1)",
  display: "flex",
  flexDirection: "column",
  position: "relative",
  zIndex: 100,
  "&::after": {
    content: '""',
    position: "absolute",
    top: 0,
    right: 0,
    width: "100%",
    height: "100%",
    background: "url(\"data:image/svg+xml,%3Csvg width='40' height='40' viewBox='0 0 40 40' xmlns='http://www.w3.org/2000/svg'%3E%3Cg fill='%23ffffff' fill-opacity='0.02'%3E%3Cpath d='M0 40L40 0H20L0 20M40 40V20L20 40'/%3E%3C/g%3E%3C/svg%3E\")",
    pointerEvents: "none",
  }
}));

const SidebarHeader = styled(Box)(({ theme }) => ({
  padding: "1.5rem",
  borderBottom: `1px solid ${theme.palette.mode === 'dark' ? 'rgba(255, 255, 255, 0.08)' : 'rgba(255, 255, 255, 0.2)'}`,
  position: "relative",
}));

const LogoContainer = styled(Box, { shouldForwardProp: (prop) => prop !== 'open' })(({ theme, open }) => ({
  display: "flex",
  alignItems: "center",
  gap: "1rem",
  justifyContent: open ? "flex-start" : "center",
  transition: "all 0.3s ease",
}));

const LogoBox = styled(motion.div)(({ theme }) => ({
  width: "56px",
  height: "56px",
  background: theme.palette.mode === 'dark' 
    ? "linear-gradient(145deg, #3a3a50 0%, #2a2a3c 100%)" 
    : "linear-gradient(145deg, #ffffff 0%, #f0f0f0 100%)",
  borderRadius: "16px",
  display: "flex",
  alignItems: "center",
  justifyContent: "center",
  padding: "8px",
  boxShadow: "0 8px 24px rgba(0, 0, 0, 0.12)",
  cursor: "pointer",
}));

const LogoImage = styled("img")({
  width: "100%",
  height: "100%",
  objectFit: "contain",
});

const LogoText = styled(Box, { shouldForwardProp: (prop) => prop !== 'open' })(({ theme, open }) => ({
  color: theme.palette.common.white,
  "& .MuiTypography-root": {
    color: theme.palette.common.white,
  },
  opacity: open ? 1 : 0,
  width: open ? "auto" : 0,
  overflow: "hidden",
  transition: "opacity 0.3s ease, width 0.3s ease",
}));

const SidebarNav = styled(Box)({
  padding: "1.5rem 0",
  flex: 1,
  overflowY: "auto",
  "&::-webkit-scrollbar": { width: "4px" },
  "&::-webkit-scrollbar-track": { background: "rgba(255,255,255,0.05)" },
  "&::-webkit-scrollbar-thumb": { background: "rgba(255,255,255,0.1)", borderRadius: "4px" },
});

const NavItem = styled(Button)(({ theme }) => ({
  width: "100%",
  justifyContent: "flex-start",
  padding: theme.spacing(1.5, 2),
  marginBottom: theme.spacing(1),
  borderRadius: theme.spacing(1),
  color: theme.palette.common.white,
  transition: "all 0.3s ease",
  "&:hover": {
    backgroundColor: alpha(theme.palette.primary.main, 0.1),
    color: theme.palette.primary.main,
    transform: "translateX(4px)",
  },
  "&.active": {
    backgroundColor: alpha(theme.palette.primary.main, 0.1),
    color: theme.palette.common.white,
    fontWeight: 600,
  },
}));

const NavText = styled(Typography)({
  fontWeight: 500,
  whiteSpace: "nowrap",
});

const AdminContent = styled(Box)({
  flex: 1,
  display: "flex",
  flexDirection: "column",
  overflow: "hidden",
  position: "relative",
});

const AdminHeader = styled(Box)(({ theme }) => ({
  height: "80px",
  background: theme.palette.background.paper,
  backdropFilter: "blur(20px)",
  borderBottom: `1px solid ${theme.palette.divider}`,
  padding: "0 2rem",
  display: "flex",
  alignItems: "center",
  justifyContent: "space-between",
  position: "sticky",
  top: 0,
  zIndex: 50,
  boxShadow: "0 4px 24px rgba(0, 0, 0, 0.04)",
}));

const HeaderLeft = styled(Box)({ 
  display: "flex", 
  alignItems: "center", 
  gap: "1rem" 
});

const HeaderRight = styled(Box)({ 
  display: "flex", 
  alignItems: "center", 
  gap: "1rem" 
});

const IconBtn = styled(IconButton)(({ theme }) => ({
  width: "44px",
  height: "44px",
  borderRadius: "12px",
  background: theme.palette.action.hover,
  border: `1px solid ${theme.palette.divider}`,
  color: theme.palette.text.secondary,
  transition: "all 0.3s ease",
  "&:hover": {
    background: theme.palette.action.selected,
    transform: "translateY(-2px)",
    boxShadow: "0 8px 16px rgba(0, 0, 0, 0.1)",
  },
}));

const SearchBox = styled(Box)(({ theme }) => ({
  display: "flex",
  alignItems: "center",
  background: theme.palette.action.hover,
  borderRadius: "12px",
  padding: "0.5rem 1rem",
  minWidth: "300px",
  border: `1px solid ${theme.palette.divider}`,
  color: theme.palette.text.secondary,
  transition: "all 0.3s ease",
  "&:hover": { 
    borderColor: theme.palette.primary.main 
  },
  "&:focus-within": {
    borderColor: theme.palette.primary.main,
    boxShadow: `0 0 0 3px ${alpha(theme.palette.primary.main, 0.1)}`,
  }
}));

const NotificationBadge = styled(Badge)(({ theme }) => ({
  "& .MuiBadge-badge": {
    backgroundColor: theme.palette.error.main,
    color: theme.palette.error.main,
    boxShadow: `0 0 0 2px ${theme.palette.background.paper}`,
    "&::after": {
      position: "absolute",
      top: 0,
      left: 0,
      width: "100%",
      height: "100%",
      borderRadius: "50%",
      animation: "ripple 1.2s infinite ease-in-out",
      border: "1px solid currentColor",
      content: '""',
    },
  },
  "@keyframes ripple": {
    "0%": {
      transform: "scale(.8)",
      opacity: 1,
    },
    "100%": {
      transform: "scale(2.4)",
      opacity: 0,
    },
  },
}));

const AdminMain = styled(Box)({
  padding: "2rem",
  overflowY: "auto",
  flex: 1,
});

const DashboardTitle = styled(Typography)(({ theme }) => ({
  fontSize: "2rem",
  fontWeight: 800,
  color: theme.palette.text.primary,
  marginBottom: "2rem",
}));

const StatIcon = styled(Box)({
  marginBottom: "1rem",
});

const StatContent = styled(Box)({
  display: "flex",
  flexDirection: "column",
  gap: "0.5rem",
});

const StatValue = styled(Typography)({
  fontSize: "2rem",
  fontWeight: 700,
});

const GlassCard = styled(Paper)(({ theme }) => ({
  background: theme.palette.background.paper,
  backdropFilter: "blur(10px)",
  padding: "1.5rem",
  borderRadius: "20px",
  boxShadow: "0 8px 32px rgba(0, 0, 0, 0.1)",
  border: `1px solid ${theme.palette.divider}`,
  height: "100%",
}));

const QuickActionButton = styled(Button)(({ theme }) => ({
  padding: "0.75rem 1.5rem",
  borderRadius: "12px",
  background: alpha(theme.palette.primary.main, 0.1),
  color: theme.palette.primary.main,
  fontWeight: 600,
  border: `1px solid ${alpha(theme.palette.primary.main, 0.2)}`,
  textTransform: "none",
  "&:hover": {
    background: alpha(theme.palette.primary.main, 0.2),
    transform: "translateY(-2px)",
    boxShadow: `0 8px 24px ${alpha(theme.palette.primary.main, 0.2)}`,
  },
}));

// Composant principal AdminDashboard
const AdminDashboard = ({ currentDarkMode, setDarkMode }) => {
  const [activeTab, setActiveTab] = useState(0);
  const [sidebarOpen, setSidebarOpen] = useState(true);
  const [stats, setStats] = useState({
    counts: {}, loading: true, error: null
  });
  const [refreshing, setRefreshing] = useState(false);
  const [notificationsData, setNotificationsData] = useState([]);

  const muiHookTheme = useTheme(); // Renommé pour éviter confusion, utilisé pour isMobile
  const isMobile = useMediaQuery(muiHookTheme.breakpoints.down("md"));

  useEffect(() => {
    if (isMobile) setSidebarOpen(false);
  }, [isMobile]);

  const loadStats = async () => {
    try {
      setRefreshing(true);

      const [horairesRes, busesRes, stationsRes, lignesRes, utilisateursRes, ticketsRes] = await Promise.all([
        getHoraires().catch(() => ({ data: [] })),
        getBuses().catch(() => ({ data: [] })),
        getStations().catch(() => ({ data: [] })),
        getLignes().catch(() => ({ data: [] })),
        getUtilisateurs().catch(() => ({ data: [] })),
        getTickets().catch(() => ({ data: [] })),
      ]);

      const processResponse = (response) => {
        if (!response) return [];
        if (Array.isArray(response)) return response;
        if (response.data && Array.isArray(response.data)) return response.data;
        return [];
      };

      const stations = processResponse(stationsRes);
      const horaires = processResponse(horairesRes);
      const buses = processResponse(busesRes);
      const lignes = processResponse(lignesRes);
      const utilisateurs = processResponse(utilisateursRes);
      const tickets = processResponse(ticketsRes);

      setStats({
        counts: {
          horaires: horaires.length,
          buses: buses.length,
          stations: stations.length,
          lignes: lignes.length,
          utilisateurs: utilisateurs.length,
          tickets: tickets.length,
        },
        loading: false,
        error: null
      });
      setNotificationsData([
        { id: 1, message: "Bus N°12 en retard de 10 minutes", severity: "warning", time: "Il y a 5 min" },
        { id: 2, message: "Nouvelle mise à jour disponible", severity: "info", time: "Il y a 30 min" },
      ]);
    } catch (error) {
      console.error("Erreur:", error);
      setStats({ counts: {}, loading: false, error: "Erreur de chargement des données" });
    } finally {
      setRefreshing(false);
    }
  };

  useEffect(() => { loadStats(); }, []);

  const handleTabChange = (index) => setActiveTab(index);
  const toggleSidebar = () => setSidebarOpen(!sidebarOpen);
  const toggleDarkModeInternal = () => setDarkMode(!currentDarkMode);

  if (stats.loading) {
    return (
      <Box sx={{ display: "flex", flexDirection: "column", justifyContent: "center", alignItems: "center", height: "100vh" }}>
        <motion.div animate={{ rotate: 360 }} transition={{ duration: 1, repeat: Infinity, ease: "linear" }}>
          <CircularProgress size={60} thickness={2} />
        </motion.div>
        <Typography variant="h6" sx={{ mt: 3, color: "text.secondary" }}>
          Chargement du tableau de bord...
        </Typography>
      </Box>
    );
  }

  const menuItems = [
    { icon: <DashboardIcon />, text: "Tableau de bord", index: 0 },
    { icon: <Schedule />, text: "Horaires", index: 1 },
    { icon: <DirectionsBus />, text: "Bus", index: 2 },
    { icon: <LocationOn />, text: "Stations", index: 3 },
    { icon: <Timeline />, text: "Lignes", index: 4 },
    { icon: <Person />, text: "Utilisateurs", index: 5 },
    { icon: <Receipt />, text: "Tickets", index: 6 },
    { icon: <Notifications />, text: "Notifications", index: 8 },
    { icon: <Info />, text: "Recommandations", index: 7 },
  ];

  const gradients = {
    horaires: "linear-gradient(135deg, #6366f1 0%, #8b5cf6 100%)",
    buses: "linear-gradient(135deg, #10b981 0%, #059669 100%)",
    stations: "linear-gradient(135deg, #f59e0b 0%, #d97706 100%)",
    lignes: "linear-gradient(135deg, #ef4444 0%, #dc2626 100%)",
    utilisateurs: "linear-gradient(135deg, #a855f7 0%, #7c3aed 100%)",
    tickets: "linear-gradient(135deg, #3b82f6 0%, #2563eb 100%)",
    notifications: "linear-gradient(135deg, #6366f1 0%, #4f46e5 100%)",
    recommandations: "linear-gradient(135deg, #14b8a6 0%, #0d9488 100%)",
  };

  return (
    <AdminContainer>
      <AdminSidebar open={sidebarOpen}>
        <SidebarHeader>
          <LogoContainer open={sidebarOpen}>
            <Tooltip title="THNYITI">
              <LogoBox
                whileHover={{ scale: 1.05 }}
                whileTap={{ scale: 0.95 }}
                onClick={toggleSidebar}
              >
                <LogoImage src={LogoImg} alt="TransportPro Logo" />
              </LogoBox>
            </Tooltip>
            <LogoText open={sidebarOpen}>
              <Typography variant="h6" fontWeight="bold">THNYITI</Typography>
              <Typography variant="body2">Gestion de Transport</Typography>
            </LogoText>
          </LogoContainer>
        </SidebarHeader>

        <SidebarNav>
          {menuItems.map((item) => (
            <Tooltip key={item.index} title={!sidebarOpen ? item.text : ""} placement="right">
              <motion.div
                whileHover={{ scale: 1.02 }}
                whileTap={{ scale: 0.98 }}
              >
                <NavItem
                  className={activeTab === item.index ? "active" : ""}
                  onClick={() => handleTabChange(item.index)}
                >
                  {item.icon}
                  <NavText className={sidebarOpen ? "" : "collapsed"}>{item.text}</NavText>
                  {activeTab === item.index && sidebarOpen && (
                    <KeyboardArrowRight sx={{ ml: "auto", opacity: 0.7 }} />
                  )}
                </NavItem>
              </motion.div>
            </Tooltip>
          ))}
        </SidebarNav>

        <Box sx={{ p: 2, borderTop: (theme) => `1px solid ${theme.palette.mode === 'dark' ? 'rgba(255,255,255,0.08)' : 'rgba(255,255,255,0.2)'}` }}>
          <Tooltip title={sidebarOpen ? "Réduire le menu" : "Étendre le menu"}>
            <IconButton
              onClick={toggleSidebar}
              sx={{
                color: "inherit",
                background: "rgba(255,255,255,0.1)",
                "&:hover": { background: "rgba(255,255,255,0.2)" },
              }}
            >
              {sidebarOpen ? <ChevronLeft /> : <MenuIcon />}
            </IconButton>
          </Tooltip>
        </Box>
      </AdminSidebar>

      <AdminContent>
        <AdminHeader>
          <HeaderLeft>
            <IconButton edge="start" color="inherit" aria-label="menu" onClick={toggleSidebar} sx={{ display: { md: "none" } }}>
                <MenuIcon />
            </IconButton>
            <SearchBox>
                <Search sx={{ mr: 1 }} />
                <input type="text" placeholder="Rechercher..." style={{ border: "none", outline: "none", background: "transparent", width: "100%", font: "inherit", color: "inherit", }} />
            </SearchBox>
          </HeaderLeft>
          <HeaderRight>
            <Tooltip title={currentDarkMode ? "Mode clair" : "Mode sombre"}>
                <IconBtn onClick={toggleDarkModeInternal}>
                    {currentDarkMode ? <Brightness7 /> : <Brightness4 />}
                </IconBtn>
            </Tooltip>
            <Tooltip title="Notifications">
                <IconBtn onClick={() => handleTabChange(8)}>
                    <NotificationBadge badgeContent={notificationsData.length}>
                        <Notifications />
                    </NotificationBadge>
                </IconBtn>
            </Tooltip>
            <Tooltip title="Rafraîchir">
                <IconBtn onClick={loadStats} disabled={refreshing}>
                    <motion.div animate={refreshing ? { rotate: 360 } : {}} transition={refreshing ? { duration: 1, repeat: Infinity, ease: "linear" } : {}}>
                        <Refresh />
                    </motion.div>
                </IconBtn>
            </Tooltip>
          </HeaderRight>
        </AdminHeader>

        <AdminMain>
          {activeTab === 0 && (
            <Fade in={true} timeout={800}>
              <Box>
                <DashboardTitle>Tableau de Bord</DashboardTitle>
                <Box sx={{ mb: 4, display: "flex", gap: 2, flexWrap: "wrap" }}>
                  <QuickActionButton startIcon={<History />} onClick={() => handleTabChange(0)}>Récent</QuickActionButton>
                  <QuickActionButton startIcon={<DirectionsBus />} onClick={() => handleTabChange(2)}>Ajouter un bus</QuickActionButton>
                  <QuickActionButton startIcon={<Person />} onClick={() => handleTabChange(5)}>Nouvel utilisateur</QuickActionButton>
                  <QuickActionButton startIcon={<Schedule />} onClick={() => handleTabChange(1)}>Créer un horaire</QuickActionButton>
                  <QuickActionButton startIcon={<Receipt />} onClick={() => handleTabChange(6)}>Émettre un ticket</QuickActionButton>
                </Box>
                <motion.div variants={containerVariant} initial="hidden" animate="visible">
                  <Grid container spacing={3} sx={{ mb: 4 }}>
                    {Object.entries(stats.counts).map(([key, value]) => (
                      <Grid item key={key} xs={12} sm={6} md={4} lg={3}>
                        <motion.div variants={itemVariant}>
                          <GradientCard>
                            <StatIcon>
                              {key === "horaires" && <Schedule sx={{ color: "white", fontSize: 32 }} />}
                              {key === "buses" && <DirectionsBus sx={{ color: "white", fontSize: 32 }} />}
                              {key === "stations" && <LocationOn sx={{ color: "white", fontSize: 32 }} />}
                              {key === "lignes" && <Timeline sx={{ color: "white", fontSize: 32 }} />}
                              {key === "utilisateurs" && <Person sx={{ color: "white", fontSize: 32 }} />}
                              {key === "tickets" && <Receipt sx={{ color: "white", fontSize: 32 }} />}
                            </StatIcon>
                            <StatContent>
                              <StatValue>{value.toLocaleString()}</StatValue>
                              <Typography variant="subtitle1" fontWeight="medium">
                                {key.charAt(0).toUpperCase() + key.slice(1)}
                              </Typography>
                            </StatContent>
                          </GradientCard>
                        </motion.div>
                      </Grid>
                    ))}
                    <Grid item xs={12} sm={6} md={4} lg={3}>
                      <motion.div variants={itemVariant}>
                        <GradientCard>
                          <StatIcon><Notifications sx={{ color: "white", fontSize: 32 }} /></StatIcon>
                          <StatContent>
                            <StatValue>{notificationsData.length}</StatValue>
                            <Typography variant="subtitle1" fontWeight="medium">Notifications</Typography>
                          </StatContent>
                        </GradientCard>
                      </motion.div>
                    </Grid>
                    <Grid item xs={12} sm={6} md={4} lg={3}>
                      <motion.div variants={itemVariant}>
                        <GradientCard>
                          <StatIcon><Info sx={{ color: "white", fontSize: 32 }} /></StatIcon>
                          <StatContent>
                            <StatValue>12</StatValue>
                            <Typography variant="subtitle1" fontWeight="medium">Recommandations</Typography>
                          </StatContent>
                        </GradientCard>
                      </motion.div>
                    </Grid>
                  </Grid>
                </motion.div>

                <Grid container spacing={3}>
                  <Grid item xs={12} md={6} lg={4}>
                    <GlassCard>
                      <Box sx={{ display: "flex", justifyContent: "space-between", alignItems: "center", mb: 3 }}>
                        <Typography variant="h6" fontWeight="bold">Lignes Populaires</Typography>
                        <IconButton size="small"><Timeline /></IconButton>
                      </Box>
                      <List sx={{ py: 0 }}>
                        <ListItem sx={{ px: 0 }}>
                          <ListItemIcon><Chip label="1" size="small" sx={{ bgcolor: "success.main", color: "white" }} /></ListItemIcon>
                          <ListItemText primary="Ligne 1 - Teboulbou ↔ city Izidhar" secondary=" Bus 1" primaryTypographyProps={{ variant: "body2", fontWeight: 500 }} secondaryTypographyProps={{ variant: "caption" }} />
                          <Chip label="+Y%" size="small" color="success" />
                        </ListItem>
                      </List>
                      <Button fullWidth variant="outlined" sx={{ mt: 2 }} onClick={() => handleTabChange(4)} endIcon={<Timeline />}>
                        Voir toutes les lignes
                      </Button>
                    </GlassCard>
                  </Grid>
                  
                  <Grid item xs={12} md={6} lg={4}>
                    <GlassCard>
                      <Box sx={{ display: "flex", justifyContent: "space-between", alignItems: "center", mb: 3 }}>
                        <Typography variant="h6" fontWeight="bold">Raccourcis</Typography>
                        <IconButton size="small"><Settings /></IconButton>
                      </Box>
                      <Grid container spacing={2}>
                        <Grid item xs={6}>
                          <Box
                            sx={{p: 2, borderRadius: "12px", background: (theme) => alpha(theme.palette.primary.main, 0.1), textAlign: "center", cursor: "pointer", '&:hover': { boxShadow: 3, transform: 'translateY(-2px)'}}}
                            onClick={() => handleTabChange(2)}
                          >
                            <Avatar sx={{ bgcolor: "primary.main", mx: "auto", mb: 1 }}> <DirectionsBus /> </Avatar>
                            <Typography variant="body2" fontWeight="medium"> Gérer les Bus </Typography>  
                          </Box>
                        </Grid>
                      </Grid>
                    </GlassCard>
                  </Grid>
                </Grid>
              </Box>
            </Fade>
          )}
{activeTab === 1 && (<Slide direction="up" in={true} timeout={500}><Box><HorairesDashboard /></Box></Slide>)}
{activeTab === 2 && (<Slide direction="up" in={true} timeout={500}><Box><BusDashboard /></Box></Slide>)}
{activeTab === 3 && (<Slide direction="up" in={true} timeout={500}><Box><StationsDashboard /></Box></Slide>)}
{activeTab === 4 && (<Slide direction="up" in={true} timeout={500}><Box><Ligne /></Box></Slide>)}
{activeTab === 5 && (<Slide direction="up" in={true} timeout={500}><Box><Utilisateurs /></Box></Slide>)}
{activeTab === 6 && (<Slide direction="up" in={true} timeout={500}><Box><Tickets /></Box></Slide>)}
{activeTab === 7 && (<Slide direction="up" in={true} timeout={500}><Box><RecommandationsDashboard /></Box></Slide>)}
{activeTab === 8 && (<Slide direction="up" in={true} timeout={500}><Box><NotificationsDashboard /></Box></Slide>)}
        </AdminMain>
      </AdminContent>
      {/* Global styles might be better placed in a dedicated CSS file or theme configuration */}
    
    </AdminContainer>
  );
};

// Wrapper pour ThemeProvider
const DashboardWithThemeProvider = () => {
  const [darkMode, setDarkMode] = useState(() => {
    const savedMode = localStorage.getItem('darkMode');
    return savedMode ? JSON.parse(savedMode) : false;
  });

  useEffect(() => {
    localStorage.setItem('darkMode', JSON.stringify(darkMode));
  }, [darkMode]);

  const theme = createTheme({
    palette: {
      mode: darkMode ? 'dark' : 'light',
      primary: { main: darkMode ? '#7c3aed' : '#1e3a8a', light: darkMode ? '#a855f7' : '#2563eb' },
      secondary: { main: darkMode ? '#f59e0b' : '#14b8a6' },
      background: { default: darkMode ? '#111827' : '#f3f4f6', paper: darkMode ? '#1f2937' : '#ffffff' },
      text: { primary: darkMode ? '#f9fafb' : '#1f2937', secondary: darkMode ? '#9ca3af' : '#6b7280' },
      success: { main: darkMode ? '#22c55e' : '#16a34a' },
      error: { main: darkMode ? '#ef4444' : '#dc2626' },
    },
    typography: { fontFamily: '"Inter", -apple-system, BlinkMacSystemFont, "Segoe UI", Roboto, "Helvetica Neue", Arial, sans-serif' },
    components: { MuiButton: { styleOverrides: { root: { borderRadius: '8px' } } } }
  });

  return (
    <ThemeProvider theme={theme}>
      <Box sx={{bgcolor: 'background.default', minHeight: '100vh'}}>
        <AdminDashboard currentDarkMode={darkMode} setDarkMode={setDarkMode} />
      </Box>
    </ThemeProvider>
  );
};

export default DashboardWithThemeProvider;