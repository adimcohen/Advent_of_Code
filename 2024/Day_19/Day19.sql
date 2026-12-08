drop table if exists AOC_2024_Day19_Designs
create table AOC_2024_Day19_Designs(DesignID int, Design varchar(100), ReverseDesign varchar(100))
create unique clustered index IX_AOC_2024_Day19_Designs on AOC_2024_Day19_Designs(ReverseDesign)
create unique index IX_AOC_2024_Day19_Designs1 on AOC_2024_Day19_Designs(DesignID)
GO
create or alter function fn_AOC_2024_Day19_FindMatch(@Towel varchar(100)) returns table
as
return with rec as
			(select reverse(@Towel) Towel, 0 Ind, len(@Towel) TotalLen, 0 Steps, cast(',' as varchar(max)) Rt
				union all
				select substring(Towel, len(s.Design) + 1, 1000) Towel, Ind + len(s.Design), TotalLen, Steps + 1, cast(concat(Rt, s.ReverseDesign, ',') as varchar(max))
				from rec r
					cross apply (select Ind + 1 NewInd) n
					inner join AOC_2024_Day19_Designs s on Towel like reverse(s.Design) + '%'
			)
		select top 1 1 Good
		from rec
		where Ind = TotalLen
GO
create or alter function fn_AOC_2024_Day19_CountMatches(@Towel varchar(100),
														@Length int,
														@Stats varchar(max)) returns table
as
return select concat(@Stats, isnull((select sum(isnull(cast(s.[value] as bigint), 1))
						from generate_series(cast(1 as int), @Length, cast(1 as int)) n
							cross apply (select right(@Towel, @Length) Pattern) p
							cross apply (select left(Pattern, n.[value]) MiniPattern) mp
							inner join AOC_2024_Day19_Designs on Design = MiniPattern
							left join string_split(@Stats, ',', 1) s on @Length - s.ordinal = n.[value]
					), ''), ',') Stt
GO
declare @Input varchar(max) =
'r, wr, b, g, bwu, rb, gb, br

brwrr
bggr
gbbr
rrbgbr
ubwu
bwurrg
brgr
bbrgwb'

drop table if exists #Input
drop table if exists #Good
drop table if exists #rec

insert into AOC_2024_Day19_Designs
select ordinal, trim([value]), reverse(trim([value]))
from string_split(left(@Input, charindex(char(13)+char(10)+char(13)+char(10), @Input, 1) - 1), ',', 1)

select ordinal ID, [value] Towel
into #Input
from string_split(replace(substring(@Input, charindex(char(13)+char(10)+char(13)+char(10), @Input, 1) + 4, len(@Input)), char(10), ''), char(13), 1)

select ID, row_number() over(order by ID) rn
into #Good
from #Input
	cross apply fn_AOC_2024_Day19_FindMatch(Towel)
option (maxrecursion 32767)

select count(*) Answer1
from #Good

;with rec as
	(select ID, 0 ln, Towel, cast('' as varchar(max)) Stt
		from #Input
		where ID in (select g.ID
						from #Good g
					)
		union all
		select r.ID, NewLn, Towel, c.Stt
		from rec r
			cross apply (select r.ln + 1 NewLn) n
			cross apply fn_AOC_2024_Day19_CountMatches(Towel, NewLn, Stt) c
		where r.ln < len(Towel)
	)
select *
into #rec
from rec
where ln = len(Towel)


select sum(cast([value] as bigint)) Answer2 
from #rec
	cross apply string_split(Stt, ',', 1)
where ordinal = ln