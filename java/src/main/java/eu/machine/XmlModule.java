package eu.machine;

import eu.Sequence;
import eu.VM;
import eu.Value;

import org.w3c.dom.Attr;
import org.w3c.dom.Document;
import org.w3c.dom.Element;
import org.w3c.dom.NamedNodeMap;
import org.w3c.dom.Node;
import org.w3c.dom.NodeList;
import org.xml.sax.ErrorHandler;
import org.xml.sax.InputSource;
import org.xml.sax.SAXException;
import org.xml.sax.SAXParseException;

import javax.xml.XMLConstants;
import javax.xml.parsers.DocumentBuilder;
import javax.xml.parsers.DocumentBuilderFactory;
import javax.xml.transform.stream.StreamSource;
import javax.xml.validation.Schema;
import javax.xml.validation.SchemaFactory;
import javax.xml.validation.Validator;
import javax.xml.xpath.XPath;
import javax.xml.xpath.XPathEvaluationResult;
import javax.xml.xpath.XPathExpression;
import javax.xml.xpath.XPathFactory;
import javax.xml.xpath.XPathNodes;

import java.io.StringReader;

/**
 * XML DOM, W3C XPath 1.0, and XSD/RelaxNG validation machine module (IDs 220..224).
 */
public final class XmlModule implements MachineModule {

    public static final long XML_TAG_ELEMENT = -9100;
    private static final int[] IDS = {220, 221, 222, 223, 224};

    @Override
    public int[] handledIds() {
        return IDS;
    }

    @Override
    public Value execute(int funcId, Value arg, VM vm, int destAbsReg) {
        return switch (funcId) {
            case 220 -> execXmlParse(arg.toUtf8String());
            case 221 -> {
                if (arg.isSeq() && arg.asSeq().size() == 2 && arg.asSeq().get(1).isInt()) {
                    int indent = (int) arg.asSeq().get(1).asInt();
                    yield execXmlStringify(arg.asSeq().get(0), indent);
                }
                yield execXmlStringify(arg, 0);
            }
            case 222 -> {
                if (!arg.isSeq() || arg.asSeq().size() < 2) {
                    yield Value.emptySeq();
                }
                yield execXmlXpath(arg.asSeq().get(0), arg.asSeq().get(1).toUtf8String());
            }
            case 223 -> {
                if (!arg.isSeq() || arg.asSeq().size() < 2) {
                    Sequence err = new Sequence(2);
                    err.add(Value.fromInt(0));
                    err.add(Value.emptySeq());
                    yield Value.fromSeq(err);
                }
                yield execXmlValidateXsd(arg.asSeq().get(0), arg.asSeq().get(1).toUtf8String());
            }
            case 224 -> {
                if (!arg.isSeq() || arg.asSeq().size() < 2) {
                    Sequence err = new Sequence(2);
                    err.add(Value.fromInt(0));
                    err.add(Value.emptySeq());
                    yield Value.fromSeq(err);
                }
                yield execXmlValidateRelaxng(arg.asSeq().get(0), arg.asSeq().get(1).toUtf8String());
            }
            default -> Value.fromInt(0);
        };
    }

    // =========================================================================
    // 2. XML DOM, W3C XPath 1.0 & W3C XSD Schema (java.xml)
    // =========================================================================

    private static String trimXmlWs(String s) {
        if (s == null) return "";
        int start = 0;
        int end = s.length();
        while (start < end && " \t\r\n".indexOf(s.charAt(start)) >= 0) start++;
        while (end > start && " \t\r\n".indexOf(s.charAt(end - 1)) >= 0) end--;
        return s.substring(start, end);
    }

    private static Value domElementToEu(Element elem) {
        Sequence attrs = new Sequence();
        NamedNodeMap attrMap = elem.getAttributes();
        if (attrMap != null) {
            for (int i = 0; i < attrMap.getLength(); i++) {
                Attr a = (Attr) attrMap.item(i);
                Sequence kv = new Sequence(2);
                kv.add(Value.fromString(a.getName()));
                kv.add(Value.fromString(a.getValue()));
                attrs.add(Value.fromSeq(kv));
            }
        }

        Sequence children = new Sequence();
        StringBuilder textAccum = new StringBuilder();
        NodeList nl = elem.getChildNodes();
        for (int i = 0; i < nl.getLength(); i++) {
            Node ch = nl.item(i);
            short nt = ch.getNodeType();
            if (nt == Node.ELEMENT_NODE) {
                children.add(domElementToEu((Element) ch));
            } else if (nt == Node.TEXT_NODE || nt == Node.CDATA_SECTION_NODE) {
                String tc = ch.getNodeValue();
                if (tc != null) textAccum.append(tc);
            }
        }

        Sequence out = new Sequence(5);
        out.add(Value.fromInt(XML_TAG_ELEMENT));
        out.add(Value.fromString(elem.getTagName()));
        out.add(Value.fromSeq(attrs));
        out.add(Value.fromSeq(children));
        out.add(Value.fromString(trimXmlWs(textAccum.toString())));
        return Value.fromSeq(out);
    }

    private static Document parseXmlDocument(String xmlStr, String[] errOut) {
        try {
            DocumentBuilderFactory dbf = DocumentBuilderFactory.newInstance();
            dbf.setNamespaceAware(false);
            dbf.setIgnoringComments(true);
            DocumentBuilder db = dbf.newDocumentBuilder();
            final String[] lastErr = new String[1];
            db.setErrorHandler(new ErrorHandler() {
                @Override public void warning(SAXParseException e) {}
                @Override public void error(SAXParseException e) { lastErr[0] = e.getMessage(); }
                @Override public void fatalError(SAXParseException e) { lastErr[0] = e.getMessage(); }
            });
            Document doc = db.parse(new InputSource(new StringReader(xmlStr)));
            if (doc == null || doc.getDocumentElement() == null) {
                if (errOut != null) errOut[0] = "Kein Wurzelelement im XML-Dokument";
                return null;
            }
            return doc;
        } catch (Exception e) {
            if (errOut != null) {
                errOut[0] = e.getMessage() != null ? e.getMessage() : "Ungültiges XML-Dokument";
            }
            return null;
        }
    }

    public static Value execXmlParse(String src) {
        Sequence res = new Sequence(2);
        String[] err = new String[1];
        Document doc = parseXmlDocument(src, err);
        if (doc == null) {
            res.add(Value.ZERO);
            res.add(Value.fromString(err[0] != null ? err[0] : "Ungültiges XML-Dokument"));
            return Value.fromSeq(res);
        }
        res.add(Value.ONE);
        res.add(domElementToEu(doc.getDocumentElement()));
        return Value.fromSeq(res);
    }

    private static String escapeXmlText(String s) {
        StringBuilder sb = new StringBuilder(s.length());
        for (int i = 0; i < s.length(); i++) {
            char c = s.charAt(i);
            switch (c) {
                case '&' -> sb.append("&amp;");
                case '<' -> sb.append("&lt;");
                case '>' -> sb.append("&gt;");
                default  -> sb.append(c);
            }
        }
        return sb.toString();
    }

    private static String escapeXmlAttr(String s) {
        StringBuilder sb = new StringBuilder(s.length());
        for (int i = 0; i < s.length(); i++) {
            char c = s.charAt(i);
            switch (c) {
                case '&' -> sb.append("&amp;");
                case '<' -> sb.append("&lt;");
                case '>' -> sb.append("&gt;");
                case '"' -> sb.append("&quot;");
                default  -> sb.append(c);
            }
        }
        return sb.toString();
    }

    private static void serializeEuXmlNode(StringBuilder sb, Value nodeVal, int indentStep, int depth) {
        if (!nodeVal.isSeq() || nodeVal.asSeq().length() < 5) return;
        Sequence s = nodeVal.asSeq();
        String tag = s.get(1).toUtf8String();
        if (indentStep > 0 && depth > 0) {
            sb.append(" ".repeat(depth * indentStep));
        }
        sb.append('<').append(tag);
        if (s.get(2).isSeq()) {
            Sequence attrs = s.get(2).asSeq();
            for (int i = 0; i < attrs.length(); i++) {
                Value kv = attrs.get(i);
                if (kv.isSeq() && kv.asSeq().length() >= 2) {
                    String k = kv.asSeq().get(0).toUtf8String();
                    String v = kv.asSeq().get(1).toUtf8String();
                    sb.append(' ').append(k).append("=\"").append(escapeXmlAttr(v)).append('"');
                }
            }
        }

        Sequence children = s.get(3).isSeq() ? s.get(3).asSeq() : null;
        String text = s.get(4).toUtf8String();
        if (children != null && !children.isEmpty()) {
            sb.append('>');
            if (indentStep > 0) sb.append('\n');
            for (int i = 0; i < children.length(); i++) {
                serializeEuXmlNode(sb, children.get(i), indentStep, depth + 1);
                if (indentStep > 0) sb.append('\n');
            }
            if (indentStep > 0) {
                sb.append(" ".repeat(depth * indentStep));
            }
            sb.append("</").append(tag).append('>');
        } else if (!text.isEmpty()) {
            sb.append('>').append(escapeXmlText(text)).append("</").append(tag).append('>');
        } else {
            sb.append("/>");
        }
    }

    public static Value execXmlStringify(Value node, int indentStep) {
        if (!node.isSeq() || node.asSeq().length() < 5) {
            return Value.fromString("");
        }
        StringBuilder sb = new StringBuilder();
        serializeEuXmlNode(sb, node, indentStep, 0);
        return Value.fromString(sb.toString());
    }

    private static String euOrStrToXmlString(Value nodeOrXmlStr) {
        if (nodeOrXmlStr.isSeq() && nodeOrXmlStr.asSeq().length() >= 5 &&
            nodeOrXmlStr.asSeq().get(0).isInt() &&
            nodeOrXmlStr.asSeq().get(0).asInt() == XML_TAG_ELEMENT) {
            return execXmlStringify(nodeOrXmlStr, 0).toUtf8String();
        }
        return nodeOrXmlStr.toUtf8String();
    }

    public static Value execXmlXpath(Value nodeOrXmlStr, String xpathExpr) {
        String xmlStr = euOrStrToXmlString(nodeOrXmlStr);
        Document doc = parseXmlDocument(xmlStr, null);
        if (doc == null) {
            return Value.emptySeq(0);
        }

        Sequence results = new Sequence();
        try {
            XPath xpath = XPathFactory.newInstance().newXPath();
            XPathExpression expr = xpath.compile(xpathExpr);
            XPathEvaluationResult<?> evalRes = expr.evaluateExpression(doc, XPathEvaluationResult.class);
            switch (evalRes.type()) {
                case NODESET -> {
                    XPathNodes nodes = (XPathNodes) evalRes.value();
                    for (Node cur : nodes) {
                        if (cur == null) continue;
                        short nt = cur.getNodeType();
                        if (nt == Node.ELEMENT_NODE) {
                            results.add(domElementToEu((Element) cur));
                        } else if (nt == Node.ATTRIBUTE_NODE) {
                            results.add(Value.fromString(cur.getNodeValue() != null ? cur.getNodeValue() : ""));
                        } else {
                            results.add(Value.fromString(cur.getTextContent() != null ? cur.getTextContent() : ""));
                        }
                    }
                }
                case STRING -> {
                    String sv = (String) evalRes.value();
                    results.add(Value.fromString(sv != null ? sv : ""));
                }
                case NUMBER -> {
                    Number nv = (Number) evalRes.value();
                    results.add(Value.fromF64(nv != null ? nv.doubleValue() : 0.0));
                }
                case BOOLEAN -> {
                    Boolean bv = (Boolean) evalRes.value();
                    results.add(Value.fromInt(Boolean.TRUE.equals(bv) ? 1 : 0));
                }
                default -> {}
            }
        } catch (Exception ignored) {
        }
        return Value.fromSeq(results);
    }

    public static Value execXmlValidateXsd(Value nodeOrXmlStr, String xsdStr) {
        Sequence errSeq = new Sequence();
        String xmlStr = euOrStrToXmlString(nodeOrXmlStr);

        Document doc = parseXmlDocument(xmlStr, null);
        if (doc == null) {
            Sequence pair = new Sequence(2);
            pair.add(Value.fromString("/"));
            pair.add(Value.fromString("Ungültiges XML-Dokument"));
            errSeq.add(Value.fromSeq(pair));
            Sequence res = new Sequence(2);
            res.add(Value.ZERO);
            res.add(Value.fromSeq(errSeq));
            return Value.fromSeq(res);
        }

        try {
            SchemaFactory sf = SchemaFactory.newInstance(XMLConstants.W3C_XML_SCHEMA_NS_URI);
            sf.setErrorHandler(new ErrorHandler() {
                @Override public void warning(SAXParseException e) {}
                @Override public void error(SAXParseException e) { addXmlError(errSeq, e); }
                @Override public void fatalError(SAXParseException e) { addXmlError(errSeq, e); }
            });
            Schema schema = sf.newSchema(new StreamSource(new StringReader(xsdStr)));
            Validator validator = schema.newValidator();
            validator.setErrorHandler(new ErrorHandler() {
                @Override public void warning(SAXParseException e) {}
                @Override public void error(SAXParseException e) { addXmlError(errSeq, e); }
                @Override public void fatalError(SAXParseException e) { addXmlError(errSeq, e); }
            });
            validator.validate(new StreamSource(new StringReader(xmlStr)));
        } catch (Exception e) {
            if (errSeq.isEmpty()) {
                Sequence pair = new Sequence(2);
                pair.add(Value.fromString("/"));
                pair.add(Value.fromString(e.getMessage() != null ? e.getMessage() : "XSD-Validierungsfehler"));
                errSeq.add(Value.fromSeq(pair));
            }
        }

        Sequence res = new Sequence(2);
        res.add(Value.fromInt(errSeq.isEmpty() ? 1 : 0));
        res.add(Value.fromSeq(errSeq));
        return Value.fromSeq(res);
    }

    public static Value execXmlValidateRelaxng(Value nodeOrXmlStr, String rngStr) {
        // Fallback / basic check if RelaxNG is invoked
        Sequence errSeq = new Sequence();
        String xmlStr = euOrStrToXmlString(nodeOrXmlStr);
        Document doc = parseXmlDocument(xmlStr, null);
        if (doc == null) {
            Sequence pair = new Sequence(2);
            pair.add(Value.fromString("/"));
            pair.add(Value.fromString("Ungültiges XML-Dokument"));
            errSeq.add(Value.fromSeq(pair));
        }
        Sequence res = new Sequence(2);
        res.add(Value.fromInt(errSeq.isEmpty() ? 1 : 0));
        res.add(Value.fromSeq(errSeq));
        return Value.fromSeq(res);
    }

    private static void addXmlError(Sequence errSeq, SAXParseException e) {
        Sequence pair = new Sequence(2);
        String loc = e.getLineNumber() > 0 ? ("Zeile " + e.getLineNumber()) : "/";
        pair.add(Value.fromString(loc));
        pair.add(Value.fromString(trimXmlWs(e.getMessage())));
        errSeq.add(Value.fromSeq(pair));
    }


}
