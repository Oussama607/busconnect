// @ts-nocheck
import React from 'react';
import { 
  List, ListItem, ListItemIcon, ListItemText, 
  Divider, Avatar, Typography, Box 
} from '@mui/material';
import {
  Dashboard as DashboardIcon,
  Schedule as ScheduleIcon,
  DirectionsBus as BusIcon,
  LocationOn as StationIcon,
  Timeline as LineIcon,
  People as UsersIcon,
  Receipt as TicketsIcon,
  Settings as SettingsIcon,
  Help as HelpIcon,
  Notifications as NotificationsIcon
} from '@mui/icons-material';
import { alpha, styled } from '@mui/material/styles';

const SidebarHeader = styled(Box)(({ theme }) => ({
  padding: theme.spacing(3, 2),
  display: 'flex',
  alignItems: 'center',
  justifyContent: 'center',
  flexDirection: 'column',
  borderBottom: `1px solid ${alpha(theme.palette.common.white, 0.1)}`,
  marginBottom: theme.spacing(2),
}));

const StyledListItem = styled(ListItem)(({ theme }) => ({
  borderRadius: theme.shape.borderRadius,
  margin: theme.spacing(0, 2, 0.5),
  padding: theme.spacing(1, 2),
  '&:hover': {
    backgroundColor: alpha(theme.palette.common.white, 0.1),
  },
  '&.Mui-selected': {
    backgroundColor: alpha(theme.palette.common.white, 0.2),
    '&:hover': {
      backgroundColor: alpha(theme.palette.common.white, 0.25),
    },
  },
}));

const Sidebar = ({ activeTab, setActiveTab }) => {
  const menuItems = [
    { icon: <DashboardIcon />, text: "Dashboard", index: 0 },
    { icon: <ScheduleIcon />, text: "Horaires", index: 1 },
    { icon: <BusIcon />, text: "Bus", index: 2 },
    { icon: <StationIcon />, text: "Stations", index: 3 },
    { icon: <LineIcon />, text: "Lignes", index: 4 },
    { icon: <UsersIcon />, text: "Utilisateurs", index: 5 },
    { icon: <TicketsIcon />, text: "Tickets", index: 6 },
  ];

  const bottomMenuItems = [
    { icon: <SettingsIcon />, text: "Paramètres", index: 7 },
    { icon: <HelpIcon />, text: "Aide", index: 8 },
  ];

  return (
    <Box className="admin-sidebar">
      <SidebarHeader>
        <Avatar 
          sx={{ 
            width: 60, 
            height: 60, 
            mb: 2,
            bgcolor: 'primary.main',
            boxShadow: '0 4px 20px rgba(0,0,0,0.2)'
          }}
        >
          <DashboardIcon fontSize="large" />
        </Avatar>
        <Typography variant="h6" sx={{ color: 'white', fontWeight: 600 }}>
          Admin Dashboard
        </Typography>
        <Typography variant="caption" sx={{ color: 'rgba(255,255,255,0.7)' }}>
Louleb Oussama         </Typography>
      </SidebarHeader>

      <List>
        {menuItems.map((item) => (
          <StyledListItem
            button
            key={item.text}
            selected={activeTab === item.index}
            onClick={() => setActiveTab(item.index)}
          >
            <ListItemIcon sx={{ color: 'white' }}>
              {item.icon}
            </ListItemIcon>
            <ListItemText 
              primary={item.text} 
              primaryTypographyProps={{ 
                variant: 'body1',
                sx: { fontWeight: activeTab === item.index ? 600 : 400 }
              }} 
            />
          </StyledListItem>
        ))}
      </List>

      <Divider sx={{ borderColor: 'rgba(255,255,255,0.1)', my: 2 }} />

      <List>
        {bottomMenuItems.map((item) => (
          <StyledListItem button key={item.text}>
            <ListItemIcon sx={{ color: 'white' }}>
              {item.icon}
            </ListItemIcon>
            <ListItemText 
              primary={item.text} 
              primaryTypographyProps={{ variant: 'body1' }} 
            />
          </StyledListItem>
        ))}
      </List>
    </Box>
  );
};

export default Sidebar;