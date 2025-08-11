
<%@ page import="java.sql.*" %>
<!DOCTYPE html>
<html lang="en">
<head>
    <meta charset="UTF-8">
    <title>Update Request Status</title>
    <meta name="viewport" content="width=device-width, initial-scale=1">
    <style>
        body {
            font-family: 'Segoe UI', Tahoma, Geneva, Verdana, sans-serif;
            background: #f4f6f8;
            margin: 0;
            padding: 20px;
        }
        .container {
            max-width: 600px;
            margin: auto;
            background: #ffffff;
            padding: 30px;
            border-radius: 10px;
            box-shadow: 0 4px 12px rgba(0,0,0,0.1);
        }
        h2 {
            text-align: center;
            color: #333;
        }
        label {
            display: block;
            margin-top: 15px;
            font-weight: bold;
            color: #555;
        }
        input, select, button {
            width: 100%;
            padding: 10px;
            margin-top: 8px;
            border: 1px solid #ccc;
            border-radius: 6px;
            font-size: 16px;
        }
        button {
            background-color: #007bff;
            color: white;
            border: none;
            margin-top: 20px;
            cursor: pointer;
        }
        button:hover {
            background-color: #0056b3;
        }
        .status-table {
            margin-top: 40px;
            width: 100%;
            border-collapse: collapse;
        }
        .status-table th, .status-table td {
            border: 1px solid #ddd;
            padding: 10px;
        }
        .status-table th {
            background-color: #f2f2f2;
            text-align: left;
        }
        .message {
            margin-top: 20px;
            padding: 10px;
            background-color: #e7f3fe;
            border-left: 6px solid #2196F3;
            color: #333;
        }
    </style>
    <script>
        function validateAndSubmit() {
            var request = document.getElementById("request").value.trim();
            var status = document.getElementById("status").value;

            if (request === "" || status === "") {
                alert("Please fill in both fields.");
                return false;
            }

            document.getElementById("updateForm").submit();
        }
    </script>
</head>
<body>
    <div class="container">
        <h2>Update Request Status</h2>
        <form id="updateForm" method="post" action="updateStatus.jsp">
            <label for="request">Request ID</label>
            <input type="text" id="request" name="request" placeholder="Enter Request ID">

            <label for="status">Status</label>
            <select id="status" name="status">
                <option value="">Select Status</option>
                <option value="2">2 - Retrigger</option>
                <option value="15">15 - Bypass</option>
                <option value="16">16 - Bypass with RDR</option>
            </select>

            <button type="button" onclick="validateAndSubmit()">Update Status</button>
        </form>

        <%
            String requestId = request.getParameter("request");
            String newStatus = request.getParameter("status");

            if (requestId != null && newStatus != null) {
                Connection conn = null;
                PreparedStatement stmt = null;

                try {
                    Class.forName("oracle.jdbc.driver.OracleDriver");
                    conn = DriverManager.getConnection("jdbc:oracle:thin:@172.24.247.7:1521:CLSSITB", "EMCDU", "EMCDU1920");

                    String sql = "UPDATE mdsrrtab SET STATUS = ?,action_date = SYSDATE,worker_pid=0  WHERE REQUEST = ?";
                    stmt = conn.prepareStatement(sql);
                    stmt.setInt(1, Integer.parseInt(newStatus));
                    stmt.setInt(2, Integer.parseInt(requestId));

                    int rowsUpdated = stmt.executeUpdate();

                    if (rowsUpdated > 0) {
                        out.println("<div class='message'>Status updated successfully!</div>");
                    } else {
                        out.println("<div class='message'>No matching request found.</div>");
                    }
                } catch (Exception e) {
                    out.println("<div class='message'>Error: " + e.getMessage() + "</div>");
                } finally {
                    if (stmt != null) stmt.close();
                    if (conn != null) conn.close();
                }
            }
        %>

        <table class="status-table">
            <thead>
                <tr>
                    <th>Status</th>
                    <th>Set by</th>
                    <th>Description</th>
                </tr>
            </thead>
            <tbody>
                <tr>
                    <td>2</td>
                    <td>Retrigger</td>
                    <td>Request sent to network via HPSA</td>
                </tr>
                <tr>
                    <td>15</td>
                    <td>BYPASS</td>
                    <td>Request is bypassed without forwarding it to the network.</td>
                </tr>
                <tr>
                    <td>16</td>
                    <td>BYPASS</td>
                    <td>The request is bypassed without forwarding it to the network, but RDR information is sent by Command Generator.</td>
                </tr>
            </tbody>
        </table>
    </div>
</body>
</html>

