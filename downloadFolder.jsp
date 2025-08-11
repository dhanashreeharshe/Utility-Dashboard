<%@ page import="com.jcraft.jsch.*" %>
<%@ page import="java.io.*" %>
<%@ page import="java.util.UUID" %>
<%@ page import="java.net.URLEncoder" %>
<%@ page contentType="application/x-tar" %>
<%
    String HPUX_HOST = "172.24.70.32";
    String HPUX_USER = "billing";
    String HPUX_PASSWORD = "Billing@Major";
    String HPUX_BASE_PATH = "/TQCBSCS-1/billing/environments/CLSSITB/WORK/DOCS";
    String HPUX_TMP_DIR = "/tmp";

    String folderName = request.getParameter("folderName");
    if (folderName == null || folderName.trim().length() == 0) {
        response.setStatus(HttpServletResponse.SC_BAD_REQUEST);
        out.print("Folder name is required.");
        return;
    }

    String tarName = folderName + "_" + UUID.randomUUID().toString().substring(0, 8) + ".tar";
    String folderPath = HPUX_BASE_PATH + "/" + folderName;
    String tarPath = HPUX_TMP_DIR + "/" + tarName;
    File tempTar = null;

    JSch jsch = new JSch();
    Session sshSession = null;
    Channel channel = null;
    ChannelSftp sftp = null;
    InputStream in = null;
    OutputStream outStream = null;

    try {
        sshSession = jsch.getSession(HPUX_USER, HPUX_HOST, 22);
        java.util.Properties sshConfig = new java.util.Properties();
        sshConfig.put("StrictHostKeyChecking", "no");
        sshSession.setConfig(sshConfig);
        sshSession.setPassword(HPUX_PASSWORD);
        sshSession.connect();

        // Create tar archive of the folder
        channel = sshSession.openChannel("exec");
        String cmd = "if [ -d \"" + folderPath + "\" ]; then cd \"" + HPUX_BASE_PATH + "\" && tar -cf \"" + tarPath + "\" \"" + folderName + "\"; else exit 1; fi";
        ((ChannelExec) channel).setCommand(cmd);
        channel.setInputStream(null);
        ((ChannelExec) channel).setErrStream(System.err);
        InputStream outCmd = channel.getInputStream();
        channel.connect();
        while (!channel.isClosed()) Thread.sleep(100);
        if (((ChannelExec) channel).getExitStatus() != 0) {
            response.setStatus(HttpServletResponse.SC_INTERNAL_SERVER_ERROR);
            out.print("Error: Folder does not exist or permission denied.");
            return;
        }
        channel.disconnect();

        // Download the .tar archive
        channel = sshSession.openChannel("sftp");
        channel.connect();
        sftp = (ChannelSftp) channel;
        tempTar = File.createTempFile("download_", ".tar");
        sftp.get(tarPath, tempTar.getAbsolutePath());

        // Prepare response headers
        String userAgent = request.getHeader("User-Agent");
        boolean isIE = (userAgent != null && userAgent.indexOf("MSIE") > -1);
        String encodedFileName = isIE
            ? URLEncoder.encode(tarName, "UTF-8")
            : new String(tarName.getBytes("UTF-8"), "ISO-8859-1");

        response.setHeader("Content-Disposition", "attachment; filename=\"" + encodedFileName + "\"");
        response.setContentLength((int) tempTar.length());

        // Stream the file
        in = new FileInputStream(tempTar);
        outStream = response.getOutputStream();
        byte[] buffer = new byte[4096];
        int bytesRead;
        while ((bytesRead = in.read(buffer)) != -1) {
            outStream.write(buffer, 0, bytesRead);
        }
        outStream.flush();

        // Cleanup on remote server
        ChannelExec cleanup = (ChannelExec) sshSession.openChannel("exec");
        cleanup.setCommand("rm -f \"" + tarPath + "\"");
        cleanup.connect();
        while (!cleanup.isClosed()) Thread.sleep(100);
        cleanup.disconnect();

    } catch (Exception e) {
        response.setStatus(HttpServletResponse.SC_INTERNAL_SERVER_ERROR);
        out.print("Error: " + e.getMessage());
    } finally {
        if (in != null) in.close();
        if (outStream != null) outStream.close();
        if (sftp != null) sftp.disconnect();
        if (channel != null) channel.disconnect();
        if (sshSession != null) sshSession.disconnect();
        if (tempTar != null && tempTar.exists()) tempTar.delete();
    }
%>
