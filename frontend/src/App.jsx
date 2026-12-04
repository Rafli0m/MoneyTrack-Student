import { ConfigProvider } from 'antd';
import idID from 'antd/locale/id_ID';
import { AuthProvider } from './context/AuthContext';
import AppRoutes from './routes/AppRoutes';

const theme = {
  token: {
    colorPrimary:    '#FFD93D',
    colorSuccess:    '#27AE60',
    colorWarning:    '#FF8C42',
    colorError:      '#E74C3C',
    borderRadius:    0,
    fontFamily:      "'Space Mono', 'Courier New', monospace",
    fontSize:        14,
    colorBgBase:     '#FFF8E7',
    colorTextBase:   '#1a1a2e',
    colorBgContainer:'#FFF8E7',
    colorBgElevated: '#FFFFFF',
    colorBorder:     '#1a1a2e',
    colorBorderSecondary: '#C0C0C0',
    colorText:       '#1a1a2e',
    colorTextSecondary: '#555566',
    colorTextTertiary: '#888899',
    colorFill:       'rgba(255, 217, 61, 0.15)',
    colorFillSecondary: 'rgba(0,0,0,0.03)',
    colorFillTertiary: 'rgba(0,0,0,0.01)',
    colorSplit:      '#C0C0C0',
    controlItemBgHover: 'rgba(255, 217, 61, 0.2)',
    controlOutline:  'rgba(74, 144, 217, 0.3)',
  },
  components: {
    Card: {
      borderRadius:  0,
      paddingLG:     20,
    },
    Button: {
      controlHeight: 36,
      borderRadius:  0,
      fontWeight:    400,
      primaryColor:  '#1a1a2e',
      defaultBg:     '#D4D0C8',
      defaultColor:  '#1a1a2e',
      defaultHoverBg: '#E8E4DC',
      defaultHoverColor: '#1a1a2e',
    },
    Input: {
      controlHeight: 38,
      borderRadius:  0,
    },
    Select: {
      controlHeight: 36,
      borderRadius:  0,
    },
    Table: {
      borderRadius:  0,
      colorBgContainer: '#FFF8E7',
    },
    Modal: {
      borderRadius:  0,
      borderRadiusLG: 0,
    },
    Progress: {
      defaultColor: '#4A90D9',
      borderRadius: 0,
    },
    DatePicker: {
      controlHeight: 36,
      borderRadius:  0,
    },
    Form: {
      labelColor: '#1a1a2e',
    },
  },
};

function App() {
  return (
    <ConfigProvider theme={theme} locale={idID}>
      <AuthProvider>
        <AppRoutes />
      </AuthProvider>
    </ConfigProvider>
  );
}

export default App;
