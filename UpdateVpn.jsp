
<%@ page import="java.sql.*" %>
<%@ page contentType="text/html;charset=UTF-8" language="java" %>
<html>
<head>
    <title>Directory Number Form</title>
</head>
<body>
    <h2>Enter Directory Number Details</h2>
    <form method="post">
        DN Number: <input type="text" name="dn_num"><br>
        VPN Name: <input type="text" name="vpn_name"><br>
        <input type="submit" value="Submit">
    </form>

<%
    String dn_num = request.getParameter("dn_num");
    String vpn_name = request.getParameter("vpn_name");

    if (dn_num != null && vpn_name != null) {
        Connection conn = null;
        PreparedStatement ps = null;
        ResultSet rs = null;

        try {
            Class.forName("oracle.jdbc.driver.OracleDriver");
            conn = DriverManager.getConnection("jdbc:oracle:thin:@172.24.247.7:1521:CLSSITB", "sysadm", "ma02j34");

            // Fetch next DN_ID
            ps = conn.prepareStatement("SELECT max_RA_DN_ID_seq.nextval FROM dual");
            rs = ps.executeQuery();
            long dn_id = 0;
            if (rs.next()) {
                dn_id = rs.getLong(1);
            }
            rs.close();
            ps.close();

            // Update directory_number_vpn
            ps = conn.prepareStatement(
                "UPDATE sysadm.directory_number_vpn SET dn_id=?, dn_num=?, vpn_id=(SELECT vpn_id FROM virtual_private_network WHERE vpn_name=?)"
            );
            ps.setLong(1, dn_id);
            ps.setString(2, dn_num);
            ps.setString(3, vpn_name);
            ps.executeUpdate();
            ps.close();

            // Insert into directory_number
            ps = conn.prepareStatement("INSERT INTO sysadm.directory_number SELECT * FROM sysadm.directory_number_vpn");
            ps.executeUpdate();
            ps.close();

            conn.commit();
            out.println("<p>Data successfully updated and inserted.</p>");
        } catch (Exception e) {
            out.println("<p>Error: " + e.getMessage() + "</p>");
        } finally {
            if (conn != null) conn.close();
        }
    }
%>

</body>
</html>

