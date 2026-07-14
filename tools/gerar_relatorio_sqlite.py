from pathlib import Path

from reportlab.lib import colors
from reportlab.lib.enums import TA_CENTER, TA_JUSTIFY
from reportlab.lib.pagesizes import A4
from reportlab.lib.styles import ParagraphStyle, getSampleStyleSheet
from reportlab.lib.units import mm
from reportlab.platypus import (
    Image,
    PageBreak,
    Paragraph,
    SimpleDocTemplate,
    Spacer,
    Table,
    TableStyle,
)


ROOT = Path(__file__).resolve().parents[1]
OUTPUT = ROOT / 'output' / 'pdf' / 'relatorio_persistencia_sqlite.pdf'
CAPTURE_DIR = ROOT / 'output' / 'capturas'
CAPTURES = [
    ('sqlite-antes.png', 'Histórico antes da persistência'),
    ('sqlite-depois.png', 'Registros persistidos após reiniciar'),
    ('sqlite-busca.png', 'Busca ou filtro SQL local'),
]


def footer(canvas, document):
    canvas.saveState()
    width, _ = A4
    canvas.setStrokeColor(colors.HexColor('#B0B0B0'))
    canvas.line(18 * mm, 13 * mm, width - 18 * mm, 13 * mm)
    canvas.setFont('Helvetica', 8)
    canvas.setFillColor(colors.HexColor('#555555'))
    canvas.drawString(18 * mm, 8.5 * mm, 'Quem é o Impostor - Persistência SQLite')
    canvas.drawRightString(width - 18 * mm, 8.5 * mm, f'Página {document.page}')
    canvas.restoreState()


def scaled_image(image_path, max_width, max_height):
    image = Image(str(image_path))
    ratio = min(max_width / image.imageWidth, max_height / image.imageHeight)
    image.drawWidth = image.imageWidth * ratio
    image.drawHeight = image.imageHeight * ratio
    return image


def build_pdf():
    OUTPUT.parent.mkdir(parents=True, exist_ok=True)
    styles = getSampleStyleSheet()
    title = ParagraphStyle(
        'TitleCustom',
        parent=styles['Title'],
        fontName='Helvetica-Bold',
        fontSize=18,
        leading=22,
        textColor=colors.black,
        alignment=TA_CENTER,
        spaceAfter=2.5 * mm,
    )
    subtitle = ParagraphStyle(
        'Subtitle',
        parent=styles['Normal'],
        fontSize=9,
        leading=11,
        textColor=colors.HexColor('#555555'),
        alignment=TA_CENTER,
        spaceAfter=4 * mm,
    )
    heading = ParagraphStyle(
        'HeadingCustom',
        parent=styles['Heading2'],
        fontName='Helvetica-Bold',
        fontSize=11.3,
        leading=14,
        textColor=colors.black,
        spaceBefore=2.2 * mm,
        spaceAfter=1.1 * mm,
        keepWithNext=True,
    )
    body = ParagraphStyle(
        'BodyCustom',
        parent=styles['BodyText'],
        fontName='Helvetica',
        fontSize=8.8,
        leading=11.2,
        alignment=TA_JUSTIFY,
        textColor=colors.black,
        spaceAfter=1.4 * mm,
    )
    list_item = ParagraphStyle(
        'ListItem',
        parent=body,
        leftIndent=4 * mm,
        firstLineIndent=-3 * mm,
        spaceAfter=0.7 * mm,
    )
    small = ParagraphStyle(
        'Small',
        parent=body,
        fontSize=7.8,
        leading=9.5,
        alignment=TA_CENTER,
    )

    document = SimpleDocTemplate(
        str(OUTPUT),
        pagesize=A4,
        rightMargin=18 * mm,
        leftMargin=18 * mm,
        topMargin=15 * mm,
        bottomMargin=18 * mm,
        title='Relatório - Persistência local com SQLite',
        author='Projeto Quem é o Impostor',
    )

    story = [
        Paragraph('Persistência local com SQLite', title),
        Paragraph(
            'Relatório técnico - Projeto Quem é o Impostor - Flutter + sqflite',
            subtitle,
        ),
        Paragraph('Funcionalidades que passaram a utilizar persistência', heading),
        Paragraph(
            'O histórico de partidas passou a utilizar SQLite por meio do '
            'pacote <b>sqflite</b>. Cada rodada finalizada é inserida '
            'automaticamente e continua disponível depois de encerrar e abrir '
            'novamente o aplicativo. A tela Histórico SQLite também permite '
            'inserir manualmente, listar, editar, favoritar, excluir e buscar '
            'registros.',
            body,
        ),
        Paragraph('Justificativa da escolha', heading),
        Paragraph(
            'Partida representa um evento relevante do domínio e mantém valor '
            'após o fim da execução. O usuário pode consultar jogadores, '
            'categoria, palavra, impostor e data, além de registrar observações '
            'e favoritos. Preferências simples permanecem no '
            'SharedPreferences; o histórico estruturado e consultável fica no '
            'SQLite.',
            body,
        ),
        Paragraph('Estrutura do banco de dados', heading),
    ]

    story.extend(
        [
            Paragraph('- <b>id:</b> INTEGER, chave primária autoincremento;', list_item),
            Paragraph('- <b>jogadores:</b> TEXT, lista convertida para JSON;', list_item),
            Paragraph('- <b>categoria, palavra e impostor:</b> TEXT;', list_item),
            Paragraph('- <b>data:</b> TEXT no formato ISO 8601;', list_item),
            Paragraph('- <b>observacao:</b> TEXT;', list_item),
            Paragraph('- <b>favorito:</b> INTEGER, usando 0 ou 1.', list_item),
            Paragraph('CRUD, busca e decisões técnicas', heading),
            Paragraph(
                '<b>Inserção:</b> fim da rodada ou formulário. '
                '<b>Listagem:</b> ordenada por data e id. '
                '<b>Atualização:</b> formulário e favorito. '
                '<b>Exclusão:</b> individual ou total. '
                '<b>Busca:</b> SQL com <b>LOWER(campo) LIKE ?</b> em categoria, '
                'palavra, impostor, jogadores e observação, combinável com '
                'favoritos. O modelo implementa <b>toMap()</b> e '
                '<b>fromMap()</b>; banco e tabela são criados automaticamente '
                'e todas as operações utilizam Future, async e await.',
                body,
            ),
            Paragraph(
                'O histórico anteriormente salvo no SharedPreferences é '
                'migrado uma única vez. Testes automatizados confirmam criação '
                'da tabela, CRUD, busca SQL, filtro, mapeamento e migração. A '
                'análise estática não encontrou problemas e o aplicativo '
                'compilou com a integração nativa do sqflite.',
                body,
            ),
            Spacer(1, 1.5 * mm),
            Paragraph(
                '<b>Referência didática:</b> exemplo exemplos_sqflite.dart do '
                'repositório graconlima/DDM-HIBRIDO-2026.1.',
                ParagraphStyle(
                    'Reference',
                    parent=body,
                    fontSize=7.7,
                    textColor=colors.HexColor('#555555'),
                ),
            ),
        ]
    )

    available_captures = [
        (CAPTURE_DIR / filename, caption)
        for filename, caption in CAPTURES
        if (CAPTURE_DIR / filename).is_file()
    ]
    if available_captures:
        story.extend([PageBreak(), Paragraph('Capturas da demonstração', title)])
        max_width = 53 * mm if len(available_captures) == 3 else 76 * mm
        cells = []
        for image_path, caption in available_captures:
            cells.append(
                [
                    scaled_image(image_path, max_width, 125 * mm),
                    Paragraph(caption, small),
                ]
            )
        capture_table = Table(
            [[Table(cell, colWidths=[max_width]) for cell in cells]],
            colWidths=[max_width + 3 * mm] * len(cells),
            hAlign='CENTER',
        )
        capture_table.setStyle(
            TableStyle(
                [
                    ('VALIGN', (0, 0), (-1, -1), 'TOP'),
                    ('BOX', (0, 0), (-1, -1), 0.6, colors.HexColor('#999999')),
                    ('INNERGRID', (0, 0), (-1, -1), 0.4, colors.HexColor('#CCCCCC')),
                    ('LEFTPADDING', (0, 0), (-1, -1), 5),
                    ('RIGHTPADDING', (0, 0), (-1, -1), 5),
                    ('TOPPADDING', (0, 0), (-1, -1), 5),
                    ('BOTTOMPADDING', (0, 0), (-1, -1), 5),
                ]
            )
        )
        story.append(capture_table)

    document.build(story, onFirstPage=footer, onLaterPages=footer)
    print(OUTPUT)


if __name__ == '__main__':
    build_pdf()
